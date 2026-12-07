using Caspian.Common;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine
{
    [Table("WorkflowsForms", Schema = "cmn")]
    public class WorkflowForm
    {
        [Key]
        public int Id { get; set; }

        public string Title { get; set; }

        public int WorkflowGroupId { get; set; }

        [ForeignKey(nameof(WorkflowGroupId))]
        public WorkflowGroup WorkflowGroup { get; set; }

        public int DataModelId { get; set; }

        [ForeignKey(nameof(DataModelId))]
        public DataModel DataModel { get; set; }

        public byte ColumnCount { get; set; }

        public string Name { get; set; }

        public string SourceFileName { get; set; }

        /// <summary>
        /// Rows of form
        /// </summary>
        [CheckOnDelete("The form has rows, so it cannot be deleted")]
        public IList<HtmlRow> Rows { get; set; }

        [CheckOnDelete("The workflow has activities, so it cannot be deleted")]
        public IList<Activity> Activities { get; set; }
    }
}
