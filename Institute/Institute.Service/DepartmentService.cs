using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;

namespace Institute.Service
{
    public class DepartmentService : BaseService<Department>
    {
        public DepartmentService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.Code).Required().UniqueAsync("A department with this code already exists");
            RuleFor(t => t.Title).Required().UniqueAsync("A department with this title already exists");
            // Deleting is blocked by the [CheckOnDelete] collections on Department: sub-departments, instructors,
            // courses and students.
        }
    }
}
