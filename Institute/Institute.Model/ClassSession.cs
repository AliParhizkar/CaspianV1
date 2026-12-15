using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>A weekly meeting of a class, such as "Monday 09:00 to 10:30". A detail row of CourseClass.</summary>
    [Table("ClassSessions", Schema = "ins")]
    public class ClassSession
    {
        [Key]
        public int Id { get; set; }

        [DisplayName("Class")]
        public int CourseClassId { get; set; }

        [ForeignKey(nameof(CourseClassId))]
        public CourseClass CourseClass { get; set; }

        [DisplayName("Day")]
        public WeekDay Day { get; set; }

        /// <summary>TimeSpan, not TimeOnly: Caspian's Timepicker is built for TimeSpan.</summary>
        [DisplayName("Start time")]
        public TimeSpan StartTime { get; set; }

        [DisplayName("End time")]
        public TimeSpan EndTime { get; set; }

        [DisplayName("Room"), MaxLength(20)]
        public string Room { get; set; }
    }
}
