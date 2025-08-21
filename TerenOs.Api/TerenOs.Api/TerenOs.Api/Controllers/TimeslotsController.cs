using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using TerenOs.Api.Data;
using TerenOs.Api.Dtos;
using TerenOs.Api.Models;

namespace TerenOs.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class TimeslotsController : ControllerBase
    {
        private readonly TerenOsDbContext _context;

        public TimeslotsController(TerenOsDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<Timeslot>>> GetTimeslots()
        {
            return await _context.Timeslots.ToListAsync();
        }

        [HttpGet("{id}")]
        public async Task<ActionResult<Timeslot>> GetTimeslot(int id)
        {
            var timeslot = await _context.Timeslots.FindAsync(id);
            if (timeslot == null) return NotFound();
            return timeslot;
        }

        [HttpPost]
        [Authorize(Roles = "Admin")]
        public async Task<ActionResult<Timeslot>> PostTimeslot(CreateTimeslotRequest tslot)
        {
            var timeslot = new Timeslot
            {
                Start = tslot.Start,
                End = tslot.End,
                CourtId = tslot.CourtId,
                Active = tslot.Active
            };

            _context.Timeslots.Add(timeslot);
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(GetTimeslot), new { id = timeslot.Id }, timeslot);
        }


        [HttpPut("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> PutTimeslot(int id, Timeslot timeslot)
        {
            if (id != timeslot.Id) return BadRequest();
            _context.Entry(timeslot).State = EntityState.Modified;
            await _context.SaveChangesAsync();
            return NoContent();
        }

        [HttpDelete("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> DeleteTimeslot(int id)
        {
            var timeslot = await _context.Timeslots.FindAsync(id);
            if (timeslot == null) return NotFound();
            _context.Timeslots.Remove(timeslot);
            await _context.SaveChangesAsync();
            return NoContent();
        }
    }
}