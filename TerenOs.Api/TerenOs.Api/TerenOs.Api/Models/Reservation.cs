using TerenOs.Api.Models;

public class Reservation
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int CourtId { get; set; }
    public int TimeslotId { get; set; }
    public string Status { get; set; } = "Pending"; // "Pending" / "Confirmed" / "Cancelled"
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
    public Court Court { get; set; } = null!;
    public Timeslot Timeslot { get; set; } = null!;
}