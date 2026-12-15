using Caspian.Engine.Model;
using System.ComponentModel;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Demo.Model
{
    /// <summary>
    /// A student. BaseEntity adds the Id and the audit columns UpsertDate and UpsertUserId, which Caspian fills on every
    /// save. CaspianContext picks the class up through its [Table] attribute, so the DbContext needs no DbSet.
    /// </summary>
    [Table("Students", Schema = "demo")]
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

        [DisplayName("Field Of Study")]
        public int FieldOfStudyId { get; set; }

        [ForeignKey(nameof(FieldOfStudyId))]
        public FieldOfStudy FieldOfStudy { get; set; }

        [DisplayName("City")]
        public int CityId { get; set; }

        /// <summary>Caspian checks on save that the city exists, without a rule.</summary>
        [ForeignKey(nameof(CityId))]
        public City City { get; set; }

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
    }
}
