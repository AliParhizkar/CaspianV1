using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>
    /// Many-to-many link: the instructor is qualified to teach the course. A class can only be given to a qualified
    /// instructor (see CourseClassService).
    /// </summary>
    [Table("InstructorCourses", Schema = "ins")]
    public class InstructorCourse
    {
        [Key]
        public int Id { get; set; }

        [DisplayName("Instructor")]
        public int InstructorId { get; set; }

        [ForeignKey(nameof(InstructorId))]
        public Instructor Instructor { get; set; }

        [DisplayName("Course")]
        public int CourseId { get; set; }

        [ForeignKey(nameof(CourseId))]
        public Course Course { get; set; }
    }
}
