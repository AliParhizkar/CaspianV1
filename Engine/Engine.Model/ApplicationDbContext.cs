using Caspian.Engine.Model;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;

namespace Engine.Model
{
    public class ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
         : IdentityDbContext<User, Role, int, UserClaim, UserMembership, UserLogin, RoleClaim, UserToken>(options)
    {
        protected override void OnModelCreating(ModelBuilder builder)
        {
            base.OnModelCreating(builder);

            builder.Entity<User>().ToTable("Users", "cmn");
            // cmn.Users.Name is a computed column (created by the Engine migrations from [ComputedSqlColumn]);
            // without this, UserManager.CreateAsync tries to insert into it and fails.
            builder.Entity<User>().Property(t => t.Name).HasComputedColumnSql("[FName] + ' ' + [LName]");
            builder.Entity<Role>().ToTable("Roles", "cmn");
            builder.Entity<UserMembership>().ToTable("UsersMembership", "cmn");
            builder.Entity<UserClaim>().ToTable("UserClaims", "cmn");
            builder.Entity<RoleClaim>().ToTable("RoleClaims", "cmn");
            builder.Entity<UserLogin>().ToTable("UserLogins", "cmn");
            builder.Entity<UserToken>().ToTable("UserTokens", "cmn");

            builder.Entity<UserMembership>().HasKey(t => t.Id);
        }
    }
}
