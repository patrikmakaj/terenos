using System;
using System.Collections.Generic;
using System.Text.Json.Serialization;
namespace TerenOs.Api.Models
{

    public class Timeslot
    {
        public int Id { get; set; }
        public DateTime Start { get; set; }
        public DateTime End { get; set; }
        public bool Active { get; set; } = true;

        public int CourtId { get; set; }
        [JsonIgnore] public Court? Court { get; set; }

        [JsonIgnore] public ICollection<Reservation>? Reservations { get; set; } = new List<Reservation>();
    }

}