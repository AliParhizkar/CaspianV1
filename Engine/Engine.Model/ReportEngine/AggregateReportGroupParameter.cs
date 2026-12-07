using Caspian.Common;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine.Model
{
    [Table("AggregateReportGroupsParameter", Schema = "cmn")]
    public class AggregateReportGroupParameter
    {
        [Key]
        public int Id { get; set; }

        public string Path { get; set; }

        public string Allis { get; set; }

        public int? ParentParameterId { get; set; }

        [ForeignKey(nameof(ParentParameterId))]
        public AggregateReportGroupParameter ParentParameter { get; set; }

        public AggregateParameterType AggregateParameterType { get; set; }

        public AggregateFunctionType? AggregateFunctionType { get; set; }

        public int ReportGroupId {  get; set; }

        [ForeignKey(nameof(ReportGroupId))]
        public ReportGroup ReportGroup { get; set; }

        [CheckOnDelete("The parameter has sub-parameters, so it cannot be deleted")]
        public IList<AggregateReportGroupParameter> Parameters { get; set; }

        [CheckOnDelete("The parameter is used in a report, so it cannot be deleted")]
        public ICollection<AggregateReportParameter> AggregateReportParameters { get; set; }
    }
}
