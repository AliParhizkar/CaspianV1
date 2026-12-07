using Caspian.Common;
using Caspian.Common.Service;

namespace Caspian.Engine.Service
{
    public class DataModelService : BaseService<DataModel>
    {
        public DataModelService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.Title).Required().UniqueAsync("A data model with this title already exists");
            RuleFor(t => t.Name).Required().UniqueAsync("A data model with this name already exists")
                .CustomValue(t => t.IsValidIdentifire(), "Use only Latin letters and digits in the name");
        }
    }

}
