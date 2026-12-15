using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Institute.Service
{
    /// <summary>Validates the instructor-course qualifications that the "Course instructors" membership page adds and removes.</summary>
    public class InstructorCourseService : BaseService<InstructorCourse>
    {
        public InstructorCourseService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.InstructorId).UniqueAsync(t => t.CourseId, "The instructor is already qualified to teach this course");
            RuleForRemove().CustomAsync(async t => await Context.Set<CourseClass>()
                .AnyAsync(u => u.CourseId == t.CourseId && u.InstructorId == t.InstructorId),
                "The instructor teaches a class of this course, so the qualification cannot be removed");
        }
    }
}
