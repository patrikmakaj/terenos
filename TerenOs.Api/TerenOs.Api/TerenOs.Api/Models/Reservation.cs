using System;

namespace TerenOs.Api.Models
{
    public class Reservation
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int CourtId { get; set; }
        public int TimeslotId { get; set; }
        public string Status { get; set; } = "Pending"; // Pending / Confirmed / Cancelled
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public User User { get; set; }
        public Court Court { get; set; }
        public Timeslot Timeslot { get; set; }
    }
}