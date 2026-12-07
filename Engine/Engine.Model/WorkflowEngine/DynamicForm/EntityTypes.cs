using Caspian.Common;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine
{
    [Table("EntityTypes", Schema = "cmn")]
    public class EntityType
    {
        [Key]
        public int Id { get; set; }

        public SubsystemKind Subsystem { get; set; }

        public string Name { get; set; }

        public string Namespace { get; set; }

        public ValidationType ValidationType { get; set; }

        public string Title { get; set; }

        [CheckOnDelete("The entity type has fields, so it cannot be deleted")]
        public IList<DataModelField> DataModelFields { get; set; }
    }
}
