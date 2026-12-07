
using Caspian.Common;
using Caspian.Common.Service;

namespace Caspian.Engine.Service
{
    public class DataModelOptionService : BaseService<DataModelOption>
    {
        public DataModelOptionService(IServiceProvider provider)
    : base(provider)
        {
            RuleFor(t => t.Title).Required().UniqueAsync("An option with this title already exists");
            RuleFor(t => t.Name).Required().UniqueAsync("An option with this name already exists")
                .Custom(t => t.Name.IsValidIdentifire(), "Use only Latin letters and digits in the name");
        }
    }
}
