using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Engine.Model.Migrations
{
    /// <inheritdoc />
    public partial class V6 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropPrimaryKey(
                name: "PK_UserClaim",
                table: "UserClaim");

            migrationBuilder.RenameTable(
                name: "UserClaim",
                newName: "UserClaims",
                newSchema: "cmn");

            migrationBuilder.AddPrimaryKey(
                name: "PK_UserClaims",
                schema: "cmn",
                table: "UserClaims",
                column: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropPrimaryKey(
                name: "PK_UserClaims",
                schema: "cmn",
                table: "UserClaims");

            migrationBuilder.RenameTable(
                name: "UserClaims",
                schema: "cmn",
                newName: "UserClaim");

            migrationBuilder.AddPrimaryKey(
                name: "PK_UserClaim",
                table: "UserClaim",
                column: "Id");
        }
    }
}
