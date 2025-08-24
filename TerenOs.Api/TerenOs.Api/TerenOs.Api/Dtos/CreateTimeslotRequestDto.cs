namespace TerenOs.Api.Dtos
{
    public class CreateTimeslotRequest
    {
        public DateTime Start { get; set; }
        public DateTime End { get; set; }
        public int CourtId { get; set; }
        public bool Active { get; set; } = true;
    }
}