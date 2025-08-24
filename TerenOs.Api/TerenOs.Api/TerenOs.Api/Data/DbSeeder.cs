using Microsoft.EntityFrameworkCore;
using TerenOs.Api.Data;
using TerenOs.Api.Models;
using System.Threading.Tasks;

public static class DbSeeder
{
    public static async Task SeedAdminAsync(TerenOsDbContext db)
    {
        var email = "admin@terenos.local";
        var exists = await db.Users.AnyAsync(u => u.Email == email);
        if (!exists)
        {
            var admin = new User
            {
                Username = "admin",
                Email = email,
                Role = "Admin",
                PasswordHash = BCrypt.Net.BCrypt.HashPassword("Admin123!"),
                IsActive = true
            };
            db.Users.Add(admin);
            await db.SaveChangesAsync();
        }
    }
}