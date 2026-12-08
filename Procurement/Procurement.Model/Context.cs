using Caspian.Common;
using System.Data.Common;

namespace Procurement.Model
{
    public class Context : CaspianContext
    {
        public Context(DbConnection connection)
            : base(connection)
        {

        }
    }
}
