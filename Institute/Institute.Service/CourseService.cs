using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;

namespace Institute.Service
{
    public class CourseService : BaseService<Course>
    {
        public CourseService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.Code).Required()
                .CheckRegularExpressions(@"^[A-Z]{2,4}\d{3}$", "The course code must be 2 to 4 capital letters followed by 3 digits, such as CS101")
                .UniqueAsync("A course with this code already exists");
            RuleFor(t => t.Title).Required();
            RuleFor(t => t.Credits).Range((byte)1, (byte)6);
        }
    }
}
