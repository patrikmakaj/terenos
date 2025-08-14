using System.Collections.Generic;

namespace TerenOs.Api.Models
{
    public class Court
    {
        public int Id { get; set; }
        public string Name { get; set; } = "";
        public string Location { get; set; } = "";
        public string Description { get; set; } = "";
        public bool Active { get; set; } = true;

        public ICollection<Timeslot> Timeslots { get; set; } = new List<Timeslot>();
        public ICollection<Reservation> Reservations { get; set; } = new List<Reservation>();
    }
}