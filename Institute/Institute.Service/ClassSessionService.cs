using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;

namespace Institute.Service
{
    /// <summary>
    /// The details service of the class/sessions pair. It derives from DetailService, so MasterDetailsService can use it
    /// to validate each session before the class is saved.
    /// </summary>
    public class ClassSessionService : DetailService<ClassSession>
    {
        public ClassSessionService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.StartTime).Custom(t => t.StartTime == TimeSpan.Zero, "Please specify the start time");
            RuleFor(t => t.EndTime).Custom(t => t.EndTime <= t.StartTime, "The end time must be after the start time");
            // Source holds the class's other sessions. New rows have temporary negative ids, so Id tells them apart.
            RuleFor(t => t.Day).Custom(t => Source != null && Source.Any(u => u.Id != t.Id && u.Day == t.Day &&
                u.StartTime < t.EndTime && t.StartTime < u.EndTime), "The session overlaps another session of the class on the same day");
        }
    }
}
