using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;

namespace Institute.Service
{
    public class StudentService : BaseService<Student>
    {
        public StudentService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.StudentNumber).Required()
                .CheckRegularExpressions(@"^\d{6,10}$", "The student number must have 6 to 10 digits")
                .UniqueAsync("A student with this number already exists");
            RuleFor(t => t.FirstName).Required();
            RuleFor(t => t.LastName).Required();
            RuleFor(t => t.Email).CheckEmail().UniqueAsync("A student with this email address already exists");
            RuleFor(t => t.BirthDate).Custom(t => t.BirthDate > DateOnly.FromDateTime(DateTime.Today).AddYears(-15),
                "A student must be at least 15 years old");
            RuleFor(t => t.Gpa).Range(0m, 4m);
            RuleForRemove().Custom(t => t.HasScholarship, "The student has a scholarship. Remove the scholarship before deleting the student");
        }
    }
}
