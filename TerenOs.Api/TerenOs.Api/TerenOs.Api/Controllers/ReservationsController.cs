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

        [HttpGet]
        [Authorize]
        public async Task<ActionResult<IEnumerable<Reservation>>> GetReservations()
        {
            return await _context.Reservations
                .Include(r => r.User)
                .Include(r => r.Court)
                .Include(r => r.Timeslot)
                .ToListAsync();
        }

        [HttpGet("{id}")]
        [Authorize]
        public async Task<ActionResult<Reservation>> GetReservation(int id)
        {
            var reservation = await _context.Reservations
                .Include(r => r.User)
                .Include(r => r.Court)
                .Include(r => r.Timeslot)
                .FirstOrDefaultAsync(r => r.Id == id);

            if (reservation == null) return NotFound();
            return reservation;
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
    }
}
