using Caspian.Common;
using Caspian.Engine.Model;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Service
{
    public class MenuService : BaseService<Menu>
    {
        public MenuService(IServiceProvider provider)
            :base(provider)
        {
            RuleFor(t => t.Title).Required(t => t.Id > 0)
                .CustomAsync(async t => await GetAll().AnyAsync(u => t.Id != u.Id && t.Title == u.Title && t.SubsystemKind == u.SubsystemKind),
                    "A menu with this title already exists in this subsystem");
            RuleFor(t => t.SourceId).Required().UniqueAsync(t => t.SubsystemKind, "An address with this number already exists");
            RuleFor(t => t.URL).Required(t => t.ShowOnMenu && t.Id > 0);
            RuleFor(t => t.MenuCategoryId).Required(t => t.ShowOnMenu && t.Id > 0)
                .Custom(t => t.MenuCategoryId.HasValue && !t.ShowOnMenu, "A menu that is not shown doesn't need a menu group");
            RuleFor(t => t.Ordering).Custom(t => t.Ordering < 0 || t.Id == 0 && t.Ordering == 0, "The ordering must be greater than zero")
                .UniqueAsync(t => t.MenuCategoryId, "The ordering must be unique within each menu group");
        }

        public async override Task<Menu> AddAsync(Menu entity)
        {
            var ordering = (await GetAll().MaxAsync(t => (int?)t.Ordering)).GetValueOrDefault() + 1;
            entity.Ordering = ordering;
            return await base.AddAsync(entity);
        }

        public async Task IncOrderingAsync(int id)
        {
            var old = await SingleAsync(id);
            var pre = await GetAll().Where(t => t.MenuCategoryId == old.MenuCategoryId && t.Ordering < old.Ordering)
                .OrderByDescending(t => t.Ordering).FirstOrDefaultAsync();
            if (pre != null)
            {
                var preOrdering = pre.Ordering;
                var oldOrdering = old.Ordering;
                //For Unique ordering set ordering to unique values
                old.Ordering = int.MaxValue;
                pre.Ordering = int.MaxValue - 1;
                await base.UpdateAsync(old);
                await base.UpdateAsync(pre);
                await SaveChangesAsync();
                ///
                pre.Ordering = oldOrdering;
                old.Ordering = preOrdering;
                await base.UpdateAsync(pre);
                await base.UpdateAsync(old);
                await SaveChangesAsync();
            }
        }

        public async Task DecOrderingAsync(int id)
        {
            var old = await SingleAsync(id);
            var next = await GetAll().Where(t => t.MenuCategoryId == old.MenuCategoryId && t.Ordering > old.Ordering).OrderBy(t => t.Ordering).FirstOrDefaultAsync();
            if (next != null)
            {
                var oldOrdering = old.Ordering;
                var nexOrdering = next.Ordering;
                //For Unique ordering set ordering to unique values
                old.Ordering = int.MaxValue;
                next.Ordering = int.MaxValue - 1;
                await base.UpdateAsync(next);
                await base.UpdateAsync(old);
                await SaveChangesAsync();
                old.Ordering = nexOrdering;
                next.Ordering = oldOrdering;
                await base.UpdateAsync(next);
                await base.UpdateAsync(old);
                await SaveChangesAsync();
            }
        }
    }
}
