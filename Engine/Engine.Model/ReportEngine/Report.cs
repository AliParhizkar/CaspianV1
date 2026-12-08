using Caspian.Common;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine.Model
{
    [Table("Reports", Schema = "cmn")]
    public class Report
    {
        [Key]
        public int Id { get; set; }

        [DisplayName("Title")]
        public string Title { get; set; }

        /// <summary>
        /// The name of report design file
        /// </summary>
        public string PrintFileName { get; set; }

        public string FilteringFileName { get; set; }

        [DisplayName("Report Type")]
        public ReportType ReportType { get; set; }

        /// <summary>
        /// The first level of sub report
        /// </summary>
        [DisplayName("Sub report level")]
        public SubReportLevel? SubReportLevel { get; set; }

        [DisplayName("Description")]
        public string Descript { get; set; }

        public int ReportGroupId { get; set; }

        [ForeignKey(nameof(ReportGroupId))]
        public ReportGroup ReportGroup { get; set; }

        [CheckOnDelete("The report has parameter(s) and can not be removed")]
        public IList<ReportParam> ReportParams { get; set; }

        [CheckOnDelete("The report includes an aggregate parameter that cannot be removed.")]
        public IList<AggregateReportParameter> AggregateReportParameters { get; set; }

        [CheckOnDelete("The report includes a panel that cannot be removed.")]
        public ICollection<TabPanel> TabPanels { get; set; }
    }
}