using Microsoft.EntityFrameworkCore;
using TerenOs.Api.Models;

namespace TerenOs.Api.Data
{
    public class TerenOsDbContext : DbContext
    {
        public TerenOsDbContext(DbContextOptions<TerenOsDbContext> options) : base(options) { }

        public DbSet<User> Users { get; set; }
        public DbSet<Court> Courts { get; set; }
        public DbSet<Timeslot> Timeslots { get; set; }
        public DbSet<Reservation> Reservations { get; set; }
    }
}