using Caspian.Common;
using Caspian.Engine.Model;
using System.ComponentModel;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>
    /// A student. BaseEntity adds the Id and the audit columns UpsertDate and UpsertUserId, which Caspian fills on every
    /// save.
    /// </summary>
    [Table("Students", Schema = "ins")]
    public class Student : BaseEntity
    {
        [DisplayName("Student number"), MaxLength(10)]
        public string StudentNumber { get; set; }

        [DisplayName("First name"), MaxLength(50)]
        public string FirstName { get; set; }

        [DisplayName("Last name"), MaxLength(50)]
        public string LastName { get; set; }

        /// <summary>Not nullable, and Gender starts at 1: Caspian asks for it on save without a rule.</summary>
        [DisplayName("Gender")]
        public Gender Gender { get; set; }

        /// <summary>Not nullable: Caspian asks for it on save without a rule.</summary>
        [DisplayName("Birth date")]
        public DateOnly BirthDate { get; set; }

        [DisplayName("Email"), MaxLength(100)]
        public string Email { get; set; }

        /// <summary>Optional (nullable): a student may not have chosen a major yet.</summary>
        [DisplayName("Major")]
        public int? MajorDepartmentId { get; set; }

        [ForeignKey(nameof(MajorDepartmentId))]
        public Department MajorDepartment { get; set; }

        [DisplayName("Level")]
        public StudentLevel Level { get; set; }

        /// <summary>Grade point average, 0.00 to 4.00. The precision also sets the decimals that NumericTextBox accepts.</summary>
        [DisplayName("GPA"), Precision(3, 2)]
        public decimal Gpa { get; set; }

        [DisplayName("Activities")]
        public StudentActivity Activities { get; set; }

        [DisplayName("Has scholarship")]
        public bool HasScholarship { get; set; }

        [DisplayName("Photo")]
        public byte[] Photo { get; set; }

        [DisplayName("Notes"), MaxLength(500)]
        public string Notes { get; set; }

        [CheckOnDelete("The student is enrolled in classes, so it cannot be deleted")]
        public IList<Enrollment> Enrollments { get; set; }
    }
}
