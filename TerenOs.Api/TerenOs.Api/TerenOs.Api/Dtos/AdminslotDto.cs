namespace TerenOs.Api.Dtos;

public class AdminslotDto
{
    public record AdminSlotDto(
        int TimeslotId,
        DateTime Start,
        DateTime End,
        bool Active,
        bool Reserved,
        int? ReservationId,
        int? UserId,
        string? Username,
        string? Email
    );
}