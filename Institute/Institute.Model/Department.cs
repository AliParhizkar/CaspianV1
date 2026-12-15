using Caspian.Common;
using Caspian.Engine.Model;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Institute.Model
{
    /// <summary>
    /// An academic department. Departments form a tree (self-reference): a faculty contains departments, which can
    /// contain sub-departments. TreeView finds the parent through the foreign key to this same type, and the children
    /// through the collection of this same type.
    /// </summary>
    [Table("Departments", Schema = "ins")]
    public class Department : BaseEntity
    {
        [DisplayName("Code"), MaxLength(10)]
        public string Code { get; set; }

        [DisplayName("Title"), MaxLength(100)]
        public string Title { get; set; }

        [DisplayName("Parent department")]
        public int? ParentDepartmentId { get; set; }

        [ForeignKey(nameof(ParentDepartmentId))]
        public Department ParentDepartment { get; set; }

        /// <summary>
        /// Every collection needs [CheckOnDelete]. With a message, Caspian refuses to delete the department while the
        /// collection has rows, and shows the message.
        /// </summary>
        [CheckOnDelete("The department has sub-departments, so it cannot be deleted")]
        public IList<Department> SubDepartments { get; set; }

        [CheckOnDelete("The department has instructors, so it cannot be deleted")]
        public IList<Instructor> Instructors { get; set; }

        [CheckOnDelete("The department has courses, so it cannot be deleted")]
        public IList<Course> Courses { get; set; }

        [CheckOnDelete("The department is the major of some students, so it cannot be deleted")]
        public IList<Student> Students { get; set; }
    }
}
