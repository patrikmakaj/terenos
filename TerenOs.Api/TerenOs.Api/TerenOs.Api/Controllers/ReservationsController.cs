using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using TerenOs.Api.Data;
using TerenOs.Api.Models;

namespace TerenOs.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ReservationsController : ControllerBase
    {
        private readonly TerenOsDbContext _context;

        public ReservationsController(TerenOsDbContext context)
        {
            _context = context;
        }

        [HttpPost]
        [Authorize]
        public async Task<ActionResult<Reservation>> PostReservation(CreateReservationRequest dto)
        {
            var uidStr = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (!int.TryParse(uidStr, out var uid))
                return Unauthorized();

            var timeslot = await _context.Timeslots
                .Include(t => t.Court)
                .FirstOrDefaultAsync(t => t.Id == dto.TimeslotId);

            if (timeslot == null) return BadRequest("Timeslot not found.");
            if (!timeslot.Active || !timeslot.Court.Active) return BadRequest("Court/timeslot inactive.");

            var overlaps = await _context.Reservations.AnyAsync(r =>
                r.CourtId == timeslot.CourtId &&
                r.Status == "Active" &&
                r.Timeslot.Start < timeslot.End &&
                timeslot.Start < r.Timeslot.End);

            if (overlaps) return Conflict("Time is already reserved.");

            var reservation = new Reservation
            {
                UserId = uid,
                CourtId = timeslot.CourtId,
                TimeslotId = dto.TimeslotId,
                Status = "Active",
                CreatedAt = DateTime.UtcNow
            };

            _context.Reservations.Add(reservation);
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(GetReservation), new { id = reservation.Id }, reservation);
        }





        [HttpPut("{id}")]
        [Authorize]
        public async Task<IActionResult> PutReservation(int id, Reservation reservation)
        {
            if (id != reservation.Id) return BadRequest();
            _context.Entry(reservation).State = EntityState.Modified;
            await _context.SaveChangesAsync();
            return NoContent();
        }

        [HttpDelete("{id}")]
        [Authorize]
        public async Task<IActionResult> DeleteReservation(int id)
        {
            var reservation = await _context.Reservations.FindAsync(id);
            if (reservation == null) return NotFound();
            _context.Reservations.Remove(reservation);
            await _context.SaveChangesAsync();
            return NoContent();
        }
        
        [HttpPost("reservations")]
[Authorize] // običan user
public async Task<ActionResult<ReservationDto>> CreateReservation(CreateReservationRequest req)
{
    var uid = int.Parse(User.FindFirst("uid")!.Value);

    var ts = await _context.Timeslots.AsNoTracking().FirstOrDefaultAsync(t => t.Id == req.TimeslotId);
    if (ts is null || !ts.Active) return NotFound("Timeslot not found.");

    // zabrani prošlost
    if (ts.End <= DateTime.UtcNow) return BadRequest("Timeslot already in the past.");

    // provjeri je li slot već zauzet
    var exists = await _context.Reservations.AnyAsync(r =>
        r.TimeslotId == req.TimeslotId && r.Status != "Cancelled");
    if (exists) return Conflict("Timeslot already reserved."); // 409

    var res = new Reservation
    {
        UserId = uid,
        CourtId = ts.CourtId,
        TimeslotId = ts.Id,
        Status = "Confirmed",
        CreatedAt = DateTime.UtcNow
    };

    _context.Reservations.Add(res);
    await _context.SaveChangesAsync();

    var dto = new ReservationDto
    {
        Id = res.Id, TimeslotId = res.TimeslotId, CourtId = res.CourtId,
        Start = ts.Start, End = ts.End, Status = res.Status
    };
    return CreatedAtAction(nameof(GetReservation), new { id = res.Id }, dto);
}

[HttpGet("reservations/{id}")]
[Authorize]
public async Task<ActionResult<ReservationDto>> GetReservation(int id)
{
    var r = await _context.Reservations
        .Include(x => x.Timeslot)
        .FirstOrDefaultAsync(x => x.Id == id);
    if (r is null) return NotFound();

    return new ReservationDto {
        Id = r.Id, TimeslotId = r.TimeslotId, CourtId = r.CourtId,
        Start = r.Timeslot.Start, End = r.Timeslot.End, Status = r.Status
    };
}

[HttpGet("mine")]
[Authorize]
public async Task<ActionResult<IEnumerable<object>>> GetMyReservations(CancellationToken ct)
{
    var uidStr = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
    if (!int.TryParse(uidStr, out var uid)) return Unauthorized();

    var items = await _context.Reservations
        .AsNoTracking()
        .Include(r => r.Court)
        .Include(r => r.Timeslot)
        .Where(r => r.UserId == uid && r.Status != "Cancelled")
        .OrderByDescending(r => r.CreatedAt)
        .Select(r => new {
            r.Id,
            r.Status,
            r.CreatedAt,
            Court = new { r.CourtId, r.Court.Name, r.Court.Location },
            Timeslot = new { r.TimeslotId, r.Timeslot.Start, r.Timeslot.End }
        })
        .ToListAsync(ct);

    return Ok(items);
}

public record AdminSlotDto(
    int Id, DateTime Start, DateTime End, bool Active, int CourtId,
    bool IsReserved, int? UserId, string? Username, string? Email);

[HttpGet("{courtId}/day")]
[Authorize(Roles = "Admin")]
public async Task<ActionResult<IEnumerable<AdminSlotDto>>> GetDayWithUsers(
    int courtId, [FromQuery] DateOnly date, CancellationToken ct)
{
    var from = date.ToDateTime(new TimeOnly(0,0), DateTimeKind.Utc);
    var to   = date.AddDays(1).ToDateTime(new TimeOnly(0,0), DateTimeKind.Utc);

    var slots = await _context.Timeslots
        .AsNoTracking()
        .Where(t => t.CourtId == courtId && t.Active && t.Start >= from && t.Start < to)
        .OrderBy(t => t.Start)
        .Select(t => new {
            t.Id, t.Start, t.End, t.Active, t.CourtId,
            Res = _context.Reservations
                .Where(r => r.TimeslotId == t.Id && r.Status != "Cancelled")
                .Select(r => new { r.UserId, r.User.Username, r.User.Email })
                .FirstOrDefault()
        })
        .ToListAsync(ct);

    var result = slots.Select(s => new AdminSlotDto(
        s.Id, s.Start, s.End, s.Active, s.CourtId,
        IsReserved: s.Res != null,
        UserId: s.Res?.UserId,
        Username: s.Res?.Username,
        Email: s.Res?.Email
    ));

    return Ok(result);
}

// ReservationsController.cs
[HttpPost("{id}/cancel")]
[Authorize]
public async Task<IActionResult> CancelReservation(int id)
{
    var uidStr = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
    if (!int.TryParse(uidStr, out var uid)) return Unauthorized();

    var r = await _context.Reservations.FindAsync(id);
    if (r is null) return NotFound();

    // samo vlasnik ili admin
    if (r.UserId != uid && !User.IsInRole("Admin")) return Forbid();

    if (r.Status == "Cancelled") return NoContent();

    var ts = await _context.Timeslots.FindAsync(r.TimeslotId);
    if (ts!.Start <= DateTime.UtcNow) return BadRequest("Too late to cancel.");

    r.Status = "Cancelled";
    await _context.SaveChangesAsync();
    return NoContent();
}


    }
}
