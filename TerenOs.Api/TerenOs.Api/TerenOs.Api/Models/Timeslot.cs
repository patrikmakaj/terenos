using System;
using System.Collections.Generic;

namespace TerenOs.Api.Models
{
    public class Timeslot
    {
        public int Id { get; set; }
        public DateTime Start { get; set; }
        public DateTime End { get; set; }

        public ICollection<Reservation> Reservations { get; set; }
    }
}