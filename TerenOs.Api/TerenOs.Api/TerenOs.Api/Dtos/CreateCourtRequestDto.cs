namespace TerenOs.Api.Dtos
{
    public class CreateCourtRequest
    {
        public string Name { get; set; } = "";
        public string Location { get; set; } = "";
        public string Description { get; set; } = "";
        public bool Active { get; set; } = true;

        public string OpenFrom { get; set; } = "09:00";
        public string OpenTo   { get; set; } = "20:00";
        public int SlotMinutes { get; set; } = 60;

        public DateOnly? StartDate { get; set; } = null;

        public int Days { get; set; } = 14;
    }

    public class GenerateScheduleRequest
    {
        public string OpenFrom { get; set; } = "09:00";
        public string OpenTo   { get; set; } = "20:00";
        public int SlotMinutes { get; set; } = 60;
        public DateOnly StartDate { get; set; } = DateOnly.FromDateTime(DateTime.UtcNow);
        public int Days { get; set; } = 14;
        public bool SkipExisting { get; set; } = true; // preskoči slotove koji već postoje
    }
}