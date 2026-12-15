using Caspian.Common;
using Caspian.Engine.Model;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>A course in the catalogue, such as "CS101 Introduction to Programming". Classes are offerings of a course.</summary>
    [Table("Courses", Schema = "ins")]
    public class Course : BaseEntity
    {
        [DisplayName("Code"), MaxLength(10)]
        public string Code { get; set; }

        [DisplayName("Title"), MaxLength(100)]
        public string Title { get; set; }

        [DisplayName("Credits")]
        public byte Credits { get; set; }

        [DisplayName("Department")]
        public int DepartmentId { get; set; }

        [ForeignKey(nameof(DepartmentId))]
        public Department Department { get; set; }

        [DisplayName("Description"), MaxLength(500)]
        public string Description { get; set; }

        [CheckOnDelete("Instructors are qualified to teach the course. Remove the qualifications first")]
        public IList<InstructorCourse> Qualifications { get; set; }

        [CheckOnDelete("The course has classes, so it cannot be deleted")]
        public IList<CourseClass> Classes { get; set; }
    }
}
