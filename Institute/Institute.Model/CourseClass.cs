using Caspian.Common;
using Caspian.Engine.Model;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>
    /// A class: one offering of a course, taught by one instructor over a date range. It is the master of its weekly
    /// sessions (master-details: saved together) and the group that students enroll in (many-to-many with data).
    /// </summary>
    [Table("Classes", Schema = "ins")]
    public class CourseClass : BaseEntity
    {
        [DisplayName("Class code"), MaxLength(20)]
        public string Code { get; set; }

        [DisplayName("Course")]
        public int CourseId { get; set; }

        [ForeignKey(nameof(CourseId))]
        public Course Course { get; set; }

        [DisplayName("Instructor")]
        public int InstructorId { get; set; }

        [ForeignKey(nameof(InstructorId))]
        public Instructor Instructor { get; set; }

        [DisplayName("Start date")]
        public DateOnly StartDate { get; set; }

        [DisplayName("End date")]
        public DateOnly EndDate { get; set; }

        [DisplayName("Room"), MaxLength(20)]
        public string Room { get; set; }

        [DisplayName("Capacity")]
        public int Capacity { get; set; }

        /// <summary>
        /// The details of the master-details pair. Deleting a class deletes its sessions: Caspian skips this check for
        /// the details collection, but the attribute is still required on every collection.
        /// </summary>
        [CheckOnDelete("The class has sessions, so it cannot be deleted")]
        public IList<ClassSession> Sessions { get; set; }

        [CheckOnDelete("Students are enrolled in the class, so it cannot be deleted")]
        public IList<Enrollment> Enrollments { get; set; }
    }
}
