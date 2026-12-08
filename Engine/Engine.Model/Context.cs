using Caspian.Common;
using System.Data.Common;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Model
{
    public class Context: CaspianContext
    {
        public Context(DbConnection connection)
            :base(connection)
        {

        }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);
            modelBuilder.Entity<User>().Property(t => t.PasswordHash).HasMaxLength(200);
            modelBuilder.Entity<UserClaim>();
        }
    }
}
