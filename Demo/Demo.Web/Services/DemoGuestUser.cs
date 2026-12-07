using Caspian.Engine.Model;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Options;

namespace Demo.Web.Services
{
    /// <summary>
    /// Settings for the demo-only guest account, bound from the "Demo:GuestUser" configuration section.
    /// </summary>
    public sealed class DemoGuestUserOptions
    {
        public const string SectionName = "Demo:GuestUser";

        /// <summary>Creates the account at startup when true. Off unless configured.</summary>
        public bool Enabled { get; set; }

        public string UserName { get; set; }

        public string Password { get; set; }

        public string FirstName { get; set; } = "Guest";

        public string LastName { get; set; } = "User";
    }

    /// <summary>
    /// Creates the demo guest account at startup if it doesn't exist yet.
    /// This is demo data, so it is deliberately not part of any migration: migrations run in every
    /// application built on Caspian, while this account should only exist where the demo is enabled.
    /// </summary>
    internal sealed class DemoGuestUserSeeder(
        IServiceScopeFactory scopeFactory,
        IOptions<DemoGuestUserOptions> options,
        ILogger<DemoGuestUserSeeder> logger) : IHostedService
    {
        public async Task StartAsync(CancellationToken cancellationToken)
        {
            var settings = options.Value;
            if (!settings.Enabled)
                return;
            if (string.IsNullOrWhiteSpace(settings.UserName) || string.IsNullOrEmpty(settings.Password))
            {
                logger.LogWarning("{Section} is enabled but UserName or Password is missing; the demo guest user was not created.",
                    DemoGuestUserOptions.SectionName);
                return;
            }

            try
            {
                using var scope = scopeFactory.CreateScope();
                var userManager = scope.ServiceProvider.GetRequiredService<UserManager<User>>();
                if (await userManager.FindByNameAsync(settings.UserName) is not null)
                    return;

                var user = new User
                {
                    UserName = settings.UserName,
                    FName = settings.FirstName,
                    LName = settings.LastName,
                };
                var result = await userManager.CreateAsync(user, settings.Password);
                if (result.Succeeded)
                    logger.LogInformation("Created the demo guest user '{UserName}'.", settings.UserName);
                else
                    logger.LogWarning("Could not create the demo guest user '{UserName}': {Errors}",
                        settings.UserName, string.Join("; ", result.Errors.Select(e => e.Description)));
            }
            catch (Exception ex)
            {
                // Demo data must never stop the application from starting (for example before the
                // database has been migrated); guest login just won't work until this succeeds.
                logger.LogWarning(ex, "Could not create the demo guest user '{UserName}'. Has the database been created and migrated?",
                    settings.UserName);
            }
        }

        public Task StopAsync(CancellationToken cancellationToken) => Task.CompletedTask;
    }

    public static class DemoGuestUserServiceCollectionExtensions
    {
        /// <summary>
        /// Registers the demo guest account seeder. It does nothing unless "Demo:GuestUser:Enabled" is true.
        /// </summary>
        public static IServiceCollection AddDemoGuestUser(this IServiceCollection services, IConfiguration configuration)
        {
            services.Configure<DemoGuestUserOptions>(configuration.GetSection(DemoGuestUserOptions.SectionName));
            services.AddHostedService<DemoGuestUserSeeder>();
            return services;
        }
    }
}
