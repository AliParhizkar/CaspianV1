using Caspian.Common;
using System.Data.Common;
using Microsoft.EntityFrameworkCore;

namespace Main.Model
{
    public class Context: CaspianContext
    {
        public Context(DbConnection connection)
            :base(connection)
        {
            ManualMigration = true;
        }

        public DbSet<DemoRequest> DemoRequests { get; set; }
    }
}
