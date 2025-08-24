using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Globalization;
using TerenOs.Api.Data;
using TerenOs.Api.Dtos;
using TerenOs.Api.Models;

namespace TerenOs.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class CourtsController : ControllerBase
    {
        private readonly TerenOsDbContext _context;
        private readonly TimeZoneInfo _tz; // lokalna TZ (po potrebi promijeni u fiksnu)

        public CourtsController(TerenOsDbContext context)
        {
            _context = context;
            _tz = TimeZoneInfo.Local;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<Court>>> GetCourts()
            => await _context.Courts.AsNoTracking().ToListAsync();

        [HttpGet("{id}")]
        public async Task<ActionResult<Court>> GetCourt(int id)
        {
            var court = await _context.Courts.AsNoTracking().FirstOrDefaultAsync(c => c.Id == id);
            return court is null ? NotFound() : court;
        }

        // Kreiranje terena + automatsko generiranje slotova
        [HttpPost]
        [Authorize(Roles = "Admin")]
        public async Task<ActionResult<Court>> PostCourt(CreateCourtRequest req)
        {
            // 1) Validacija ulaza
            if (!TryParseHm(req.OpenFrom, out var from) || !TryParseHm(req.OpenTo, out var to))
                return BadRequest("OpenFrom/OpenTo moraju biti u formatu HH:mm (npr. 09:00).");

            if (to <= from) return BadRequest("OpenTo mora biti nakon OpenFrom.");
            if (req.SlotMinutes <= 0 || req.SlotMinutes > 720) return BadRequest("SlotMinutes mora biti u intervalu 1..720.");
            if (req.Days <= 0 || req.Days > 180) return BadRequest("Days mora biti 1..180.");

            var court = new Court
            {
                Name        = req.Name,
                Location    = req.Location,
                Description = req.Description,
                Active      = req.Active
            };

            await using var tx = await _context.Database.BeginTransactionAsync();
            try
            {
                _context.Courts.Add(court);
                await _context.SaveChangesAsync();

                var startDate = req.StartDate ?? DateOnly.FromDateTime(DateTime.UtcNow);
                await GenerateSlotsAsync(court.Id, startDate, req.Days, from, to, req.SlotMinutes, skipExisting: true);

                await tx.CommitAsync();
                return CreatedAtAction(nameof(GetCourt), new { id = court.Id }, new {
                    court.Id, court.Name, court.Location, court.Description, court.Active
                });
            }
            catch (Exception ex)
            {
                await tx.RollbackAsync();
                // po želji: log ex
                return Problem("Došlo je do greške prilikom kreiranja terena/rasporeda.");
            }
        }

        // Regeneracija/produženje rasporeda
        [HttpPost("{id}/schedule")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> GenerateSchedule(int id, GenerateScheduleRequest req)
        {
            var court = await _context.Courts.FindAsync(id);
            if (court is null) return NotFound();

            if (!TryParseHm(req.OpenFrom, out var from) || !TryParseHm(req.OpenTo, out var to))
                return BadRequest("OpenFrom/OpenTo moraju biti u formatu HH:mm (npr. 09:00).");

            if (to <= from) return BadRequest("OpenTo mora biti nakon OpenFrom.");
            if (req.SlotMinutes <= 0 || req.SlotMinutes > 720) return BadRequest("SlotMinutes mora biti 1..720.");
            if (req.Days <= 0 || req.Days > 180) return BadRequest("Days mora biti 1..180.");

            try
            {
                await GenerateSlotsAsync(court.Id, req.StartDate, req.Days, from, to, req.SlotMinutes, req.SkipExisting);
                return NoContent();
            }
            catch
            {
                return Problem("Došlo je do greške prilikom generiranja rasporeda.");
            }
        }

        // Sigurniji PUT (bez overpostinga)
        [HttpPut("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> PutCourt(int id, Court update)
        {
            var court = await _context.Courts.FindAsync(id);
            if (court is null) return NotFound();

            court.Name        = update.Name;
            court.Location    = update.Location;
            court.Description = update.Description;
            court.Active      = update.Active;

            await _context.SaveChangesAsync();
            return NoContent();
        }

        [HttpDelete("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> DeleteCourt(int id)
        {
            var court = await _context.Courts.FindAsync(id);
            if (court == null) return NotFound();

            // ako nema cascade delete-a, ručno obriši slotove
            var slots = await _context.Timeslots.Where(t => t.CourtId == id).ToListAsync();
            if (slots.Count > 0) _context.Timeslots.RemoveRange(slots);

            _context.Courts.Remove(court);
            await _context.SaveChangesAsync();
            return NoContent();
        }
        
        [HttpGet("{courtId}/timeslots")]
        public async Task<ActionResult<IEnumerable<Timeslot>>> GetSlots(
            int courtId, [FromQuery] DateOnly? date, [FromQuery] bool onlyFree = true)
        {
            var q = _context.Timeslots.AsNoTracking().Where(t => t.CourtId == courtId && t.Active);
            if (date is { } d)
            {
                var from = d.ToDateTime(new TimeOnly(0,0), DateTimeKind.Utc);
                var to   = d.AddDays(1).ToDateTime(new TimeOnly(0,0), DateTimeKind.Utc);
                q = q.Where(t => t.Start >= from && t.Start < to);
            }
            if (onlyFree)
                q = q.Where(t => !_context.Reservations.Any(r => r.TimeslotId == t.Id && r.Status != "Cancelled"));
            return Ok(await q.OrderBy(t => t.Start).ToListAsync());
        }


        // Helpers

        private static bool TryParseHm(string hm, out TimeSpan ts)
            => TimeSpan.TryParseExact(hm, @"hh\:mm", CultureInfo.InvariantCulture, out ts);

        /// <summary>
        /// Generira slotove; radi u lokalnoj vremenskoj zoni (_tz), a u bazu sprema UTC.
        /// </summary>
        private async Task GenerateSlotsAsync(
            int courtId,
            DateOnly startDate,
            int days,
            TimeSpan openFrom,
            TimeSpan openTo,
            int slotMinutes,
            bool skipExisting = true)
        {
            var nowUtc = DateTime.UtcNow;
            var toCreate = new List<Timeslot>();

            // Pripremi set postojećih slotova (samo u rasponu) da se izbjegne AnyAsync po slotu
            DateOnly lastDate = startDate.AddDays(days - 1);
            var dayStartLocal = startDate.ToDateTime(TimeOnly.FromTimeSpan(openFrom));
            var dayEndLocal   = lastDate.ToDateTime(TimeOnly.FromTimeSpan(openTo));
            var rangeStartUtc = TimeZoneInfo.ConvertTimeToUtc(dayStartLocal, _tz);
            var rangeEndUtc   = TimeZoneInfo.ConvertTimeToUtc(dayEndLocal, _tz);

            HashSet<(DateTime Start, DateTime End)> existing = new();
            if (skipExisting)
            {
                var existingInRange = await _context.Timeslots
                    .Where(t => t.CourtId == courtId && t.Start >= rangeStartUtc && t.End <= rangeEndUtc)
                    .Select(t => new { t.Start, t.End })
                    .ToListAsync();

                foreach (var e in existingInRange)
                    existing.Add((e.Start, e.End));
            }

            for (int d = 0; d < days; d++)
            {
                var date = startDate.AddDays(d);

                // lokalno vrijeme tog dana
                var cursorLocal   = date.ToDateTime(TimeOnly.FromTimeSpan(openFrom));
                var endOfDayLocal = date.ToDateTime(TimeOnly.FromTimeSpan(openTo));

                while (cursorLocal < endOfDayLocal)
                {
                    var nextLocal = cursorLocal.AddMinutes(slotMinutes);
                    if (nextLocal > endOfDayLocal) break;

                    // konverzija u UTC
                    var startUtc = TimeZoneInfo.ConvertTimeToUtc(cursorLocal, _tz);
                    var endUtc   = TimeZoneInfo.ConvertTimeToUtc(nextLocal, _tz);

                    // preskoči prošlost
                    if (endUtc <= nowUtc)
                    {
                        cursorLocal = nextLocal;
                        continue;
                    }

                    if (skipExisting && existing.Contains((startUtc, endUtc)))
                    {
                        cursorLocal = nextLocal;
                        continue;
                    }

                    toCreate.Add(new Timeslot
                    {
                        CourtId = courtId,
                        Start   = startUtc,
                        End     = endUtc,
                        Active  = true
                    });

                    cursorLocal = nextLocal;
                }
            }

            if (toCreate.Count > 0)
            {
                _context.Timeslots.AddRange(toCreate);
                await _context.SaveChangesAsync();
            }
        }
    }
}
