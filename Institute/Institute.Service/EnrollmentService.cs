using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Institute.Service
{
    /// <summary>Validates enrollments: the "Class students" membership page adds them, and the "Grades" page edits the grade.</summary>
    public class EnrollmentService : BaseService<Enrollment>
    {
        public EnrollmentService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.StudentId).UniqueAsync(t => t.CourseClassId, "The student is already enrolled in this class");

            RuleFor(t => t.CourseClassId).CustomAsync(async t => t.Id == 0 && t.CourseClassId > 0 &&
                await Context.Set<Enrollment>().CountAsync(u => u.CourseClassId == t.CourseClassId) >=
                await Context.Set<CourseClass>().Where(u => u.Id == t.CourseClassId).Select(u => u.Capacity).FirstOrDefaultAsync(),
                "The class is full");

            RuleFor(t => t.EnrollmentDate).CustomAsync(async t =>
            {
                var endDate = await Context.Set<CourseClass>().Where(u => u.Id == t.CourseClassId)
                    .Select(u => (DateOnly?)u.EndDate).FirstOrDefaultAsync();
                return endDate.HasValue && t.EnrollmentDate > endDate.Value;
            }, "The class has already ended on the enrollment date");

            // Range needs a not-nullable type, so the nullable grade uses Custom.
            RuleFor(t => t.Grade).Custom(t => t.Grade < 0 || t.Grade > 100, "The grade must be between 0 and 100");

            RuleForRemove().Custom(t => t.Grade.HasValue, "The student has a grade in this class, so the enrollment cannot be removed");
        }
    }
}
