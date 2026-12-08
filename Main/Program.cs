using Aspose.Words;
using Caspian.Common;
using Caspian.Common.Service;
using Caspian.Engine.Model;
using Caspian.Engine.Service;
using Caspian.UI;
using Caspian.UI.Service;
using Engine.Model;
using Engine.Web.Pages.Account;
using Main.Model;
using Main.Service;
using Microsoft.AspNetCore.Components;
using Microsoft.AspNetCore.Components.Authorization;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Syncfusion.Blazor;
using System.Data.Common;
using System.Globalization;
using UIComponent;

namespace Main
{
    internal class Program
    {
        static void Main(string[] args)
        {
            var builder = WebApplication.CreateBuilder();
            ConfigureCulture();
            builder.Services.AddRazorComponents()
                .AddInteractiveServerComponents()
                .AddInteractiveWebAssemblyComponents();
            builder.Environment.CreateFileAndFolder();
            builder.Services.AddLogging(loggerBuilder =>
            {
                loggerBuilder.ClearProviders();
                loggerBuilder.AddConsole();
                loggerBuilder.AddProvider(new CaspianConsoleLoggerProvider(builder));
            });
            builder.Logging.ClearProviders();
            builder.Logging.AddConsole();
            builder.Services.AddSyncfusionBlazor();
            var persistKeyPath = Path.Combine(builder.Environment.ContentRootPath, "PersistKey");
            builder.Services.AddDataProtection()
                .PersistKeysToFileSystem(new DirectoryInfo(persistKeyPath))
                .SetApplicationName("SharedCookieApp");
            string domain = null;
            new License().SetLicense($"{builder.Environment.ContentRootPath}\\Aspose.Total.NET.lic");
            Stimulsoft.Base.StiLicense.Key = "6vJhGtLLLz2GNviWmUTrhSqnOItdDwjBylQzQcAOiHkO46nMQvol4ASeg91in+mGJLnn2KMIpg3eSXQSgaFOm15+0l" +
"hekKip+wRGMwXsKpHAkTvorOFqnpF9rchcYoxHXtjNDLiDHZGTIWq6D/2q4k/eiJm9fV6FdaJIUbWGS3whFWRLPHWC" +
"BsWnalqTdZlP9knjaWclfjmUKf2Ksc5btMD6pmR7ZHQfHXfdgYK7tLR1rqtxYxBzOPq3LIBvd3spkQhKb07LTZQoyQ" +
"3vmRSMALmJSS6ovIS59XPS+oSm8wgvuRFqE1im111GROa7Ww3tNJTA45lkbXX+SocdwXvEZyaaq61Uc1dBg+4uFRxv" +
"yRWvX5WDmJz1X0VLIbHpcIjdEDJUvVAN7Z+FW5xKsV5ySPs8aegsY9ndn4DmoZ1kWvzUaz+E1mxMbOd3tyaNnmVhPZ" +
"eIBILmKJGN0BwnnI5fu6JHMM/9QR2tMO1Z4pIwae4P92gKBrt0MqhvnU1Q6kIaPPuG2XBIvAWykVeH2a9EP6064e11" +
"PFCBX4gEpJ3XFD0peE5+ddZh+h495qUc1H2B";
            if (!builder.Environment.IsProduction())
            {
                CS.Con = builder.Configuration.GetConnectionString("TestDB");
                domain = ".localhost";
                #region Localization
                // Set the resx file folder path to access
                builder.Services.AddLocalization(options => options.ResourcesPath = "Resources");

                var supportedCultures = new[] { "en-US", "de-DE", "fr-CH", "zh-CN" };
                var localizationOptions = new RequestLocalizationOptions()
                            .SetDefaultCulture("en-US")
                            .AddSupportedCultures(supportedCultures)
                            .AddSupportedUICultures(supportedCultures);
                #endregion
            }
            else
            {
                CS.Con = builder.Configuration.GetConnectionString("ServerDb");
                domain = builder.Configuration.GetSection("Authentication:Domain").Value;
            }
            builder.Services.AddScoped<DbConnection>(sp => new SqlConnection(CS.Con));
            MultiLanguage.CanDefineLanguage = Convert.ToBoolean(builder.Configuration.GetSection("ChangePage").Value);
            if (builder.Environment.IsStaging())
            {
                builder.Services.ConfigureApplicationCookie(options =>
                {
                    options.Cookie.Name = ".AspNet.SharedCookie";
                    options.Cookie.Domain = domain;
                    options.Cookie.Path = "/";
                    options.Cookie.SecurePolicy = CookieSecurePolicy.None;
                });
            }
            builder.Services.AddScoped<IBaseService<DemoRequest>, DemoRequestService>();
            builder.Services.AddCascadingAuthenticationState();
            builder.Services.AddAuthentication(options =>
            {
                options.DefaultScheme = IdentityConstants.ApplicationScheme;
                options.DefaultSignInScheme = IdentityConstants.ExternalScheme;
            }).AddIdentityCookies();
            builder.Services.AddHttpClient();
            builder.Services.AddScoped<Caspian.Common.Client.CaspianDataService>();
            builder.Services.AddScoped<BatchServiceData>();
            builder.Services.AddScoped<Caspian.UI.Client.BasePageService>();
            builder.Services.AddScoped<CaspianDataService>();
            builder.Services.AddScoped<IdentityUserAccessor>();
            builder.Services.AddScoped<IdentityRedirectManager>();
            builder.Services.AddScoped<AuthenticationStateProvider, IdentityRevalidatingAuthenticationStateProvider>();
            builder.Services.AddScoped<ReportParamService>();
            builder.Services.AddCaspianUIComponentsServices();
            builder.Services.AddSingleton(t =>
            {
                using var sqlConnection = new SqlConnection(CS.Con);
                using var context = new Caspian.Engine.Model.Context(sqlConnection);

                return new SingletonMenuService()
                {
                    Categories = context.Set<MenuCategory>().ToList(),
                    Menus = context.Set<Menu>().ToList()
                };
            });
            #region Inject Service for each entity service
            typeof(Demo.Service.CityService).Assembly.InjectServices(builder.Services);
            typeof(Caspian.Engine.Service.ReportParamService).Assembly.InjectServices(builder.Services);
            typeof(Investment.Service.InvestmentUnitService).Assembly.InjectServices(builder.Services);
            typeof(Marketing.Service.ProductCategoryService).Assembly.InjectServices(builder.Services);
            typeof(Warehouse.Service.BranchService).Assembly.InjectServices(builder.Services);
            typeof(Accounting.Service.SimpleDataService).Assembly.InjectServices(builder.Services);
            typeof(Procurement.Service.PurchasingSpecialistService).Assembly.InjectServices(builder.Services);
            typeof(PaymentAndReceipt.Service.CurrencyService).Assembly.InjectServices(builder.Services);

            
            #endregion
            builder.Services.AddControllers();
            #region Inject Context For each entity model
            builder.Services.AddScoped<Main.Model.Context>();
            builder.Services.AddScoped<Accounting.Model.Context>();
            builder.Services.AddScoped<Demo.Model.Context>();
            builder.Services.AddScoped<Caspian.Engine.Model.Context>();
            builder.Services.AddScoped<Investment.Model.Context>();
            builder.Services.AddScoped<Marketing.Model.MarketingContext>();
            builder.Services.AddScoped<Warehouse.Model.Context>();
            builder.Services.AddScoped<Procurement.Model.Context>();
            builder.Services.AddScoped<PaymentAndReceipt.Model.Context>();
            #endregion
            builder.Services.AddScoped<BaseComponentService>();
            builder.Services.AddDbContext<ApplicationDbContext>(options => options.UseSqlServer(CS.Con));
            builder.Services.AddAuthenticationCore();
            var uri = builder.Environment.ContentRootPath;
            builder.Services.AddIdentityCore<User>(options => options.Password.RequireNonAlphanumeric = false)
                .AddEntityFrameworkStores<ApplicationDbContext>()
                .AddSignInManager()
                .AddDefaultTokenProviders();
            var app = builder.Build();
            if (app.Environment.IsDevelopment())
            {
                app.UseWebAssemblyDebugging();
                app.UseDeveloperExceptionPage();
            }
            else
            {
                /// The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
                //app.UseHsts();
            }
            if (!builder.Environment.IsDevelopment())
            {
                //using var context = new Caspian.Engine.Model.Context();
                //context.Database.Migrate();
                //UserService.AddFirstUser();
            }
            // Configure the HTTP request pipeline.
            //app.UseHttpsRedirection();
            app.UseStaticFiles();
            app.UseRouting();
            app.UseAuthentication();
            app.UseAuthorization();
            app.UseAntiforgery();
            app.MapRazorComponents<Main.Components.App>()
                .AddInteractiveServerRenderMode()
                .AddInteractiveWebAssemblyRenderMode()
                .AddAdditionalAssemblies(typeof(ReportGenerator.Client._Imports).Assembly);
            #region Rout mapping  for all subsystem
            app.MapCaspianProjectWhen<Engine.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Engine") ||
                httpContext.Request.Path.StartsWithSegments("/Account"));
            app.MapCaspianProjectWhen<Accounting.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Accounting"));
            app.MapCaspianProjectWhen<Demo.Web.App>(httpContext => 
                httpContext.Request.Path.StartsWithSegments("/Demo"));
            app.MapCaspianProjectWhen<Investment.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Investment"));
            app.MapCaspianProjectWhen<Marketing.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Marketing"));
            app.MapCaspianProjectWhen<Warehouse.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Warehouse"));
            app.MapCaspianProjectWhen<Procurement.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/Procurement"));
            app.MapCaspianProjectWhen<PaymentAndReceipt.Web.App>(httpContext =>
                httpContext.Request.Path.StartsWithSegments("/PaymentAndReceipt"));
            #endregion
            app.MapAdditionalIdentityEndpoints();
            app.MapControllers();
            ////if (!builder.Environment.IsDevelopment())
            ////{
            ////    if (Directory.EnumerateFiles(builder.Environment.ContentRootPath + "/PersistKey").Any())
            ////        app.Urls.Add("https://localhost:443");
            ////    app.Urls.Add("http://localhost:80");
            ////}
            app.Run();
        }

        static void ConfigureCulture()
        {
            CultureInfo culture = new CultureInfo("en-US");
            culture.DateTimeFormat.ShortDatePattern = "yyyy/MM/dd";
            Thread.CurrentThread.CurrentCulture = culture;
            Thread.CurrentThread.CurrentUICulture = culture;
            CultureInfo.DefaultThreadCurrentCulture = culture;
            CultureInfo.DefaultThreadCurrentUICulture = culture;
        }
    }
}