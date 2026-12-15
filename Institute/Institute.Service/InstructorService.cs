using Caspian.Common;
using Institute.Model;
using Caspian.Common.Service;

namespace Institute.Service
{
    public class InstructorService : BaseService<Instructor>
    {
        public InstructorService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.FirstName).Required();
            RuleFor(t => t.LastName).Required();
            RuleFor(t => t.Email).Required().CheckEmail().UniqueAsync("An instructor with this email address already exists");
            RuleFor(t => t.Phone).CheckRegularExpressions(@"^\+?[0-9 ]{7,20}$", "The phone number may only contain digits and spaces, with an optional + at the start");
            RuleFor(t => t.HireDate).Custom(t => t.HireDate > DateOnly.FromDateTime(DateTime.Today), "The hire date cannot be in the future");
            // Gender, Rank, HireDate and Department need no Required rule: Caspian asks for not-nullable enums, dates
            // and foreign keys on its own.
        }
    }
}
