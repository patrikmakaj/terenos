public class CreateReservationRequest
{
    public int TimeslotId { get; set; }
}
public class ReservationDto
{
    public int Id { get; set; }
    public int TimeslotId { get; set; }
    public int CourtId { get; set; }
    public DateTime Start { get; set; }  // UTC
    public DateTime End { get; set; }    // UTC
    public string Status { get; set; } = "Confirmed";
}