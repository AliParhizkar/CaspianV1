using System;
using Demo.Model;
using Caspian.Common;
using Caspian.Common.Service;

namespace Demo.Service
{
    /// <summary>
    /// Data access and business rules for students. Caspian registers it automatically (Main/Program.cs calls
    /// InjectServices for the Demo.Service assembly), and runs these rules on every insert, update and delete,
    /// whether from a page or from code.
    /// <para>
    /// Rules that need no code here: Gender, Level, BirthDate and CityId are required, because they are not nullable,
    /// and the city must exist.
    /// </para>
    /// </summary>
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

            // Runs only on delete.
            RuleForRemove().Custom(t => t.HasScholarship, "The student has a scholarship. Remove the scholarship before deleting the student");
        }
    }
}
