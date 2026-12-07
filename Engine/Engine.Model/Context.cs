using Caspian.Common;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Model
{
    public class Context: CaspianContext
    {
        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);
            modelBuilder.Entity<User>().Property(t => t.PasswordHash).HasMaxLength(200);
            // Same table ASP.NET Identity reads at sign-in (see ApplicationDbContext); it was dbo.UserClaim before V6.
            modelBuilder.Entity<UserClaim>().ToTable("UserClaims", "cmn");
        }
    }
}
