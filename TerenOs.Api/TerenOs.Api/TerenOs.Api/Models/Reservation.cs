using TerenOs.Api.Models;

using System.Text.Json.Serialization;

public class Reservation
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int CourtId { get; set; }
    public int TimeslotId { get; set; }
    public string Status { get; set; } = "Pending";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    [JsonIgnore] public User User { get; set; } = null!;
    [JsonIgnore] public Court Court { get; set; } = null!;
    public Timeslot Timeslot { get; set; } = null!; 
}
