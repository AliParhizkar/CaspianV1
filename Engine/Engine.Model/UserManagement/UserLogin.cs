using Microsoft.AspNetCore.Identity;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine.Model
{
    [Table("UsersLogins", Schema = "cmn")]
    public class UserLogin : IdentityUserLogin<int> 
    {
        [Key]
        public int Id { get; set; }

        public string IPAddress { get; set; }

        /// Browser user agents are typically 100-250 characters; Login.razor truncates to this length.
        [MaxLength(UserAgentMaxLength)]
        public string UserAgent { get; set; }

        public const int UserAgentMaxLength = 200;

        public DateTime LoginDate { get; set; }

        [MaxLength(500)]
        public string PageUrl { get; set; }
    }
}
