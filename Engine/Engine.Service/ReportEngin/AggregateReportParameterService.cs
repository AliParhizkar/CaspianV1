using Caspian.Engine.Model;
using Caspian.Common.Service;

namespace Caspian.Engine.Service
{
    public class AggregateReportParameterService : DetailService<AggregateReportParameter>
    {
        public AggregateReportParameterService(IServiceProvider provider)
            :base(provider)
        {
            
        }
    }
}
