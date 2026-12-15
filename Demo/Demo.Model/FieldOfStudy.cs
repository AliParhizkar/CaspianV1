using Caspian.Common;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Demo.Model
{
    [Table("FieldsOfStudy", Schema = "demo")]
    public class FieldOfStudy
    {
        [Key]
        public int Id { get; set; }

        [Required, MaxLength(100)]
        public string Name { get; set; }

        [Required, MaxLength(30)]
        public string Code { get; set; }

        [MaxLength(200)]
        public string Description { get; set; }

        [CheckOnDelete("This field of study has associated students and cannot be deleted.")]
        public ICollection<Student> Students { get; set; }
    }
}
