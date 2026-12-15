using Caspian.Common;
using Caspian.Engine.Model;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>An instructor. Belongs to one department (one-to-many) and is qualified to teach some courses (many-to-many).</summary>
    [Table("Instructors", Schema = "ins")]
    public class Instructor : BaseEntity
    {
        [DisplayName("First name"), MaxLength(50)]
        public string FirstName { get; set; }

        [DisplayName("Last name"), MaxLength(50)]
        public string LastName { get; set; }

        [DisplayName("Gender")]
        public Gender Gender { get; set; }

        [DisplayName("Email"), MaxLength(100)]
        public string Email { get; set; }

        [DisplayName("Phone"), MaxLength(20)]
        public string Phone { get; set; }

        [DisplayName("Hire date")]
        public DateOnly HireDate { get; set; }

        [DisplayName("Rank")]
        public AcademicRank Rank { get; set; }

        [DisplayName("Department")]
        public int DepartmentId { get; set; }

        [ForeignKey(nameof(DepartmentId))]
        public Department Department { get; set; }

        /// <summary>The courses the instructor may teach. The membership page on a course adds and removes these rows.</summary>
        [CheckOnDelete("The instructor is qualified to teach some courses. Remove the qualifications first")]
        public IList<InstructorCourse> Qualifications { get; set; }

        [CheckOnDelete("The instructor teaches classes, so it cannot be deleted")]
        public IList<CourseClass> Classes { get; set; }
    }
}
