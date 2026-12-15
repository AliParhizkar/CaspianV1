using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Institute.Service
{
    /// <summary>
    /// The master of the class/sessions pair. MasterDetailsService validates every session with ClassSessionService,
    /// saves the class and all session changes in one transaction, and deletes the sessions with the class.
    /// </summary>
    public class CourseClassService : MasterDetailsService<CourseClass, ClassSession>
    {
        public CourseClassService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.Code).Required().UniqueAsync("A class with this code already exists");
            RuleFor(t => t.Room).Required();
            RuleFor(t => t.Capacity).Range(1, 500);
            RuleFor(t => t.EndDate).Custom(t => t.EndDate < t.StartDate, "The end date must be on or after the start date");

            // Ties three relationships together: the class's instructor must have a qualification row for its course.
            RuleFor(t => t.InstructorId).CustomAsync(async t => t.InstructorId > 0 && t.CourseId > 0 &&
                !await Context.Set<InstructorCourse>().AnyAsync(u => u.InstructorId == t.InstructorId && u.CourseId == t.CourseId),
                "The instructor is not qualified to teach this course");

            RuleFor(t => t.Capacity).CustomAsync(async t => t.Id > 0 &&
                await Context.Set<Enrollment>().CountAsync(u => u.CourseClassId == t.Id) > t.Capacity,
                "More students are enrolled than the new capacity allows");

            // DetailService.Source holds the sessions as they will be after saving (loaded, added and edited rows).
            RuleFor(t => t.Sessions).Custom(t => DetailService.Source != null && DetailService.Source.Count == 0,
                "A class needs at least one weekly session");
        }
    }
}
