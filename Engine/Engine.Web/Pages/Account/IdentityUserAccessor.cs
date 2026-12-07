using Caspian.Engine.Model;
using Microsoft.AspNetCore.Identity;

namespace Engine.Web.Pages.Account
{
    public sealed class IdentityUserAccessor(UserManager<User> userManager, IdentityRedirectManager redirectManager)
    {
        /// <summary>
        /// Returns the signed-in user. If there is none, starts a redirect to Account/InvalidUser and returns null,
        /// so callers must check for null and return.
        /// </summary>
        public async Task<User> GetRequiredUserAsync(HttpContext context)
        {
            var user = await userManager.GetUserAsync(context.User);

            if (user is null)
            {
                redirectManager.RedirectToWithStatus("Account/InvalidUser", $"Error: Unable to load user with ID '{userManager.GetUserId(context.User)}'.", context);
            }

            return user;
        }
    }
}