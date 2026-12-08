using Caspian.Common;
using System.Data.Common;

namespace Marketing.Model
{
    public class MarketingContext : CaspianContext
    {
        public MarketingContext(DbConnection connection)
            : base(connection)
        {

        }
    }
}
