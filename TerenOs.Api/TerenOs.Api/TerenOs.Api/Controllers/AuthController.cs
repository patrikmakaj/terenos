using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using BCrypt.Net;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using TerenOs.Api.Data;
using TerenOs.Api.Dtos;
using TerenOs.Api.Models;

namespace TerenOs.Api.Controllers
{
    [AllowAnonymous]
    [ApiController]
    [Route("api/[controller]")]
    public class AuthController : ControllerBase
    {
        private readonly TerenOsDbContext _db;
        private readonly IConfiguration _cfg;

        public AuthController(TerenOsDbContext db, IConfiguration cfg)
        {
            _db = db;
            _cfg = cfg;
        }

        [AllowAnonymous]
        [HttpPost("register")]
        public async Task<ActionResult<AuthResponse>> Register(RegisterRequest req, CancellationToken ct)
        {
            var emailTaken = await _db.Users.AnyAsync(u => u.Email == req.Email, ct);
            if (emailTaken) return BadRequest("Email already in use.");
            var usernameTaken = await _db.Users.AnyAsync(u => u.Username == req.Username, ct);
            if (usernameTaken) return BadRequest("Username already in use.");

            var user = new User
            {
                Username = req.Username,
                Email = req.Email,
                PasswordHash = BCrypt.Net.BCrypt.HashPassword(req.Password),
                Role = "User"
            };

            _db.Users.Add(user);
            await _db.SaveChangesAsync(ct);

            var (token, exp) = IssueJwt(user);
            return Ok(new AuthResponse(token, exp, user.Role, user.Id, user.Username, user.Username, user.Email));
        }


        [AllowAnonymous]
        [HttpPost("login")]
        public async Task<ActionResult<AuthResponse>> Login(LoginRequest req, CancellationToken ct)
        {
            var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == req.Email, ct);
            if (user == null) return Unauthorized("Invalid credentials.");
            if (!BCrypt.Net.BCrypt.Verify(req.Password, user.PasswordHash)) return Unauthorized("Invalid credentials.");

            var (token, exp) = IssueJwt(user);
            return new AuthResponse(token, exp, user.Role, user.Id, user.Username, user.Username, user.Email);
        }

        private (string token, DateTime exp) IssueJwt(User u)
        {
            var issuer = _cfg["Jwt:Issuer"];
            var audience = _cfg["Jwt:Audience"];
            
            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_cfg["Jwt:Key"]!));
            var expires = DateTime.UtcNow.AddHours(int.Parse(_cfg["Jwt:ExpiresHours"] ?? "8"));

            var claims = new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, u.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Email, u.Email),
                new Claim(ClaimTypes.NameIdentifier, u.Id.ToString()), 
                new Claim(ClaimTypes.Name, u.Username),
                new Claim(ClaimTypes.Role, u.Role)
            };


            var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
            var token = new JwtSecurityToken(issuer, audience, claims, expires: expires, signingCredentials: creds);
            return (new JwtSecurityTokenHandler().WriteToken(token), expires);
        }
    }
}
