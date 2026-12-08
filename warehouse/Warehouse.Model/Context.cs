using Caspian.Common;
using System.Data.Common;

namespace Warehouse.Model
{
    public class Context : CaspianContext
    {
        public Context(DbConnection connection)
            : base(connection)
        {
            
        }
    }
}
