using Caspian.Common;
using Caspian.Engine.Model;
using Caspian.Common.Service;

namespace Caspian.Engine.Service
{
    public class ReportGroupService : MasterDetailsService<ReportGroup, ReportGroupParameter>
    {
        public ReportGroupService(IServiceProvider provider)
            :base(provider)
        {
            RuleFor(t => t.Title).Required().UniqueAsync("A report with this title has already been registered in the system.");
            RuleFor(t => t.NameSpace).Required();
            RuleFor(t => t.ClassTitle).Required();
            RuleFor(t => t.MethodName).Required();
        }

        async public override Task UpdateAsync(ReportGroup entity)
        {
            var old = await SingleAsync(entity.Id);
            old.Disable = entity.Disable;
            old.Descript = entity.Descript;
            await base.UpdateAsync(old);
        }

        public override Task<ReportGroup> RemoveAsync(int id)
        {
            throw new Exception("امکان حذف گروه گزارش وجود ندارد.");
        }
    }
}
