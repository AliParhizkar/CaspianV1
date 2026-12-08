using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Main.Model
{
    [Table("DemoRequests")]
    public class DemoRequest
    {
        [Key]
        public int Id { get; set; }

        [MaxLength(250), DisplayName("Full name")]
        public string FullName { get; set; }

        [MaxLength(200), DisplayName("Company name")]
        public string CompanyName { get; set; }

        [MaxLength(350), DisplayName("Work email")]
        public string WorkEmail { get; set; }

        [MaxLength(200), DisplayName("Job title")]
        public string JobTitle { get; set; }

        [MaxLength(300), DisplayName("Company Website")]
        public string CompanyWebsite { get; set; }

        [MaxLength(500), DisplayName("Additional information")]
        public string AdditionalInformation { get; set; }
    }
}
