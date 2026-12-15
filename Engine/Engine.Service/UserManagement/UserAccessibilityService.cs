using Caspian.Common;
using Caspian.Engine.Model;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Service
{
    public class MenuAccessibilityService : BaseService<MenuAccessibility>
    {
        public MenuAccessibilityService(IServiceProvider provider) :
            base(provider)
        {
            RuleFor(t => t.UserId).Custom(t => t.RoleId == null && t.UserId == null, "Either the user or the role must be specified")
                .Custom(t => t.RoleId.HasValue && t.UserId.HasValue, "Only one of the user and the role can be specified");

            RuleFor(t => t.RoleId).Custom(t => t.RoleId == null && t.UserId == null, "Either the user or the role must be specified")
                .Custom(t => t.RoleId.HasValue && t.UserId.HasValue, "Only one of the user and the role can be specified");
        }

        /// <summary>
        /// کد تمامی منوهایی که کاربر به آنها دسترسی دارد را برمی گرداند
        /// </summary>
        /// <param name="userId"></param>
        /// <returns></returns>
        public async Task<IList<int>> GetUserMenus(int userId)
        {
            if (userId == 1)
            {
                var qqq = new MenuService(ServiceProvider).GetAll().ToList();

                return await new MenuService(ServiceProvider).GetAll().Where(t => t.ShowOnMenu)
                    .Select(t => t.Id).ToListAsync();
            }
            var query = GetAll().Where(t => t.UserId == userId || t.Role.Memberships.Any(u => u.UserId == userId))
                .Select(t => t.MenuId).Distinct();
            return await query.ToListAsync();
        }
    }
}
