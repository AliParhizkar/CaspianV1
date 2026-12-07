using Caspian.Common;
using Caspian.Engine.Model;
using Caspian.Common.Service;
using System.Security.Cryptography;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Identity;

namespace Caspian.Engine.Service
{
    public class UserService: BaseService<User>
    {
        public string OldPassword { get; set; }

        public UserService(IServiceProvider provider) :
            base(provider)
        {
            RuleFor(t => t.UserName).Required().UniqueAsync("This user name already exists");

            RuleFor(t => t.LName).Required();

            RuleFor(t => t.Password).Required(t => t.Id == 0)
                .Custom(t => t.Id == 0 && t.Password.HasValue() && t.Password.Length < 8, "The password must have at least 8 characters")
                .Custom(t =>
                {
                    if (t.Id > 0)
                        return false;
                    if (t.Password != null)
                    {
                        foreach (var chr in t.Password)
                            if (!Char.IsAscii(chr))
                                return true;
                    }
                    return false;
                }, "Use only Latin letters, digits and special characters in the password").
                Custom(t => 
                {
                    if (t.Id > 0)
                        return false;
                    bool hasUppercase = false, haseLowercase = false, hasNumber = false;
                    if (t.Password != null)
                    {
                        foreach (var chr in t.Password)
                        {
                            if (char.IsDigit(chr))
                                hasNumber = true;
                            if (chr >= 'A' && chr < 'Z')
                                hasUppercase = true;
                            if (chr > 'a' && chr < 'z')
                                haseLowercase = true;
                        }
                        return !(hasUppercase && haseLowercase && hasNumber);
                    }
                    return false;
                }, "The password must contain lowercase and uppercase Latin letters and digits");

            RuleFor(t => t.Email).UniqueAsync("A user with this email address already exists");

            RuleFor(t => t.MobileNumber).UniqueAsync("A user with this mobile number already exists");
        }

        public async Task<User> GetGuest()
        {
            return await GetAll().SingleOrDefaultAsync(t => t.UserName == "Guest");
        }

        public async override Task<User> AddAsync(User entity)
        {
            entity.Password = CreateMD5(entity.Password);
            return await base.AddAsync(entity);
        }

        public async override Task UpdateAsync(User entity)
        {
            var old = await SingleAsync(entity.Id);
            entity.Password = old.Password;
            entity.UserName = old.UserName;
            await base.UpdateAsync(entity);
        }

        public static string CreateMD5(string input)
        {
            using var md5 = MD5.Create();
            var inputBytes = System.Text.Encoding.ASCII.GetBytes(input);
            byte[] hashBytes = md5.ComputeHash(inputBytes);
            return Convert.ToHexString(hashBytes);
        }

        public static void AddFirstUser()
        {
            using var context = new Context();
            if (!context.Set<User>().Any())
            {
                var user = new User()
                {
                    UserName = "admin",
                    ConcurrencyStamp = "80dc35cd-0333-4877-b63c-3ae9ee7a929b",
                    LName = "مدیر سیستم",
                    Email = "Ali@gmail.com",
                    NormalizedUserName = "ADMIN",
                    NormalizedEmail = "Ali@gmail.com",
                    EmailConfirmed = true,
                    LockoutEnabled = true,
                    SecurityStamp = "LEBVHBFAN4XKRPLEXVJ7XA4FEEYJNZ7C",
                };
                user.PasswordHash = new PasswordHasher<User>().HashPassword(user, "Ali123456");

                context.Set<User>().Add(user);
                context.SaveChanges();
            }
        }
    }
}
