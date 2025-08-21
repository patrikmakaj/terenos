using System;
using System.Collections.Generic;

namespace TerenOs.Api.Models
{
    public class Timeslot
    {
        public int Id { get; set; }
        public DateTime Start { get; set; }   // koristi ove u controlleru
        public DateTime End { get; set; }

        public bool Active { get; set; } = true;

        public int CourtId { get; set; }
        public Court? Court { get; set; } = null!;

        public ICollection<Reservation>? Reservations { get; set; } = new List<Reservation>();
    }
}