using System.Reflection;
using System.Resources;
using System.Globalization;

namespace Caspian.Common.Localization
{
    /// <summary>
    /// Translates the texts that Caspian shows to users: validation messages, button titles, pager text and so on.
    /// <para>
    /// The English text is both the default and the lookup key, so code always contains readable English and a missing
    /// translation falls back to English. Translations live in resource files next to this class:
    /// <c>CaspianTexts.resx</c> lists every English text, <c>CaspianTexts.fa.resx</c> holds the Persian ones.
    /// </para>
    /// <para>
    /// A module adds its own texts with <see cref="AddResources"/>. A text that no resource file contains, such as a
    /// message a module still writes in Persian, is returned unchanged.
    /// </para>
    /// </summary>
    public static class CaspianTexts
    {
        static readonly object sync = new();
        static ResourceManager[] managers =
        {
            new ResourceManager("Caspian.Common.Localization.CaspianTexts", typeof(CaspianTexts).Assembly)
        };

        /// <summary>
        /// Adds a module's resource files. Their texts are searched after the ones already added.
        /// </summary>
        public static void AddResources(ResourceManager manager)
        {
            ArgumentNullException.ThrowIfNull(manager);
            lock (sync)
            {
                if (!managers.Any(t => t.BaseName == manager.BaseName))
                    managers = [.. managers, manager];
            }
        }

        /// <summary>
        /// Adds every text resource of an assembly: the resource files named <c>Localization/&lt;Name&gt;Texts.resx</c>.
        /// Caspian calls this for each module's service assembly when it registers the module's services.
        /// </summary>
        public static void AddResources(Assembly assembly)
        {
            const string suffix = ".resources";
            foreach (var name in assembly.GetManifestResourceNames())
            {
                if (name.Contains(".Localization.") && name.EndsWith("Texts" + suffix))
                    AddResources(new ResourceManager(name[..^suffix.Length], assembly));
            }
        }

        /// <summary>
        /// The culture whose resource files hold the texts of a language. English, the default, uses the neutral files.
        /// </summary>
        public static CultureInfo GetCulture(Language? language)
        {
            return language switch
            {
                Language.Fa => CultureInfo.GetCultureInfo("fa"),
                _ => CultureInfo.InvariantCulture
            };
        }

        /// <summary>
        /// Returns the translation of an English text, or the text itself if there is no translation.
        /// </summary>
        public static string Get(string text, Language? language)
        {
            if (string.IsNullOrEmpty(text))
                return text;
            var culture = GetCulture(language);
            foreach (var manager in managers)
            {
                var value = manager.GetString(text, culture);
                if (value != null)
                    return value;
            }
            return text;
        }

        /// <summary>
        /// Translates an English format text, such as "Please specify the {0}", and then fills in its arguments.
        /// </summary>
        public static string Format(string text, Language? language, params object[] args)
        {
            return string.Format(Get(text, language), args);
        }
    }
}
