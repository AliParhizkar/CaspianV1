using Caspian.Common;

namespace Institute.Model
{
    /// <summary>
    /// The Institute module's DbContext. CaspianContext adds every class in this assembly that has a [Table] attribute,
    /// so no DbSet properties are needed. The schema ("ins") comes from SubsystemKind.Institute.
    /// </summary>
    public class Context : CaspianContext
    {

    }
}
