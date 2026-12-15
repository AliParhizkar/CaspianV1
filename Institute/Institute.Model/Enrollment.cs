using System.ComponentModel;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>
    /// Many-to-many link with data: the student is enrolled in the class on a date, and later gets a grade.
    /// </summary>
    [Table("Enrollments", Schema = "ins")]
    public class Enrollment
    {
        [Key]
        public int Id { get; set; }

        [DisplayName("Class")]
        public int CourseClassId { get; set; }

        [ForeignKey(nameof(CourseClassId))]
        public CourseClass CourseClass { get; set; }

        [DisplayName("Student")]
        public int StudentId { get; set; }

        [ForeignKey(nameof(StudentId))]
        public Student Student { get; set; }

        [DisplayName("Enrollment date")]
        public DateOnly EnrollmentDate { get; set; }

        /// <summary>0 to 100. Empty until the instructor grades the student.</summary>
        [DisplayName("Grade"), Precision(5, 2)]
        public decimal? Grade { get; set; }
    }
}
