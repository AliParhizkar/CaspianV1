using Caspian.Common;
using Microsoft.AspNetCore.Identity;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Engine.Model
{
    [Table("Roles", Schema = "cmn")]
    public class Role : IdentityRole<int>
    {
        [Key]
        public override int Id { get; set; }

        [DisplayName("Name")]
        public override string Name { get; set; }

        /// <summary>
        /// Overridden, as in User, without IdentityRole's default (a new Guid): grid searches filter on every non-null
        /// string of the search entity, so the default made role grids match no rows.
        /// </summary>
        public override string ConcurrencyStamp { get; set; }

        [CheckOnDelete("The role has members and it is not possible to delete it")]
        public ICollection<UserMembership> Memberships { get; set; }

        [CheckOnDelete("The role has menus and it is not possible to delete it")]
        public ICollection<MenuAccessibility> MenuAccessibilities { get; set; }
    }
}