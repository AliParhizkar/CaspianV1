using Main.Model;
using Caspian.Common.Service;
using Caspian.Common;

namespace Main.Service
{
    public class DemoRequestService : BaseService<DemoRequest>, IBaseService<DemoRequest>
    {
        public DemoRequestService(IServiceProvider provider) 
            :base(provider)
        {
            RuleFor(t => t.FullName).Required();
            RuleFor(t => t.CompanyName).Required();
            RuleFor(t => t.WorkEmail).Required().CheckEmail();
            RuleFor(t => t.CompanyWebsite).CheckUrl("Website url is invalid");
        }
    }
}
