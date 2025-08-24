namespace TerenOs.Api.Dtos
{
    public record RegisterRequest(string? FullName, string Username, string Email, string Password);
    public record LoginRequest(string Email, string Password);
    public record AuthResponse(string Token, DateTime ExpiresAt, string Role, int UserId, string FullName, string Username, string Email);
}