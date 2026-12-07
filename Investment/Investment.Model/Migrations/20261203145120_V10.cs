using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Investment.Model.Migrations
{
    /// <inheritdoc />
    public partial class V10 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_InsuranceCompanies_AccountingCodes_AccountingCodeId",
                schema: "ivm",
                table: "InsuranceCompanies");

            migrationBuilder.DropForeignKey(
                name: "FK_OrganPost_OrganUnits_OrganUnitId",
                table: "OrganPost");

            migrationBuilder.DropPrimaryKey(
                name: "PK_OrganPost",
                table: "OrganPost");

            migrationBuilder.RenameTable(
                name: "OrganPost",
                newName: "OrganPosts",
                newSchema: "ivm");

            migrationBuilder.RenameIndex(
                name: "IX_OrganPost_OrganUnitId",
                schema: "ivm",
                table: "OrganPosts",
                newName: "IX_OrganPosts_OrganUnitId");

            migrationBuilder.AddPrimaryKey(
                name: "PK_OrganPosts",
                schema: "ivm",
                table: "OrganPosts",
                column: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_InsuranceCompanies_AccountingCodes_AccountingCodeId",
                schema: "ivm",
                table: "InsuranceCompanies",
                column: "AccountingCodeId",
                principalSchema: "acc",
                principalTable: "AccountingCodes",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_OrganPosts_OrganUnits_OrganUnitId",
                schema: "ivm",
                table: "OrganPosts",
                column: "OrganUnitId",
                principalSchema: "ivm",
                principalTable: "OrganUnits",
                principalColumn: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_InsuranceCompanies_AccountingCodes_AccountingCodeId",
                schema: "ivm",
                table: "InsuranceCompanies");

            migrationBuilder.DropForeignKey(
                name: "FK_OrganPosts_OrganUnits_OrganUnitId",
                schema: "ivm",
                table: "OrganPosts");

            migrationBuilder.DropPrimaryKey(
                name: "PK_OrganPosts",
                schema: "ivm",
                table: "OrganPosts");

            migrationBuilder.EnsureSchema(
                name: "acc");

            migrationBuilder.RenameTable(
                name: "OrganPosts",
                schema: "ivm",
                newName: "OrganPost");

            migrationBuilder.RenameIndex(
                name: "IX_OrganPosts_OrganUnitId",
                table: "OrganPost",
                newName: "IX_OrganPost_OrganUnitId");

            migrationBuilder.AddPrimaryKey(
                name: "PK_OrganPost",
                table: "OrganPost",
                column: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_InsuranceCompanies_AccountingCodes_AccountingCodeId",
                schema: "ivm",
                table: "InsuranceCompanies",
                column: "AccountingCodeId",
                principalSchema: "acc",
                principalTable: "AccountingCodes",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);

            migrationBuilder.AddForeignKey(
                name: "FK_OrganPost_OrganUnits_OrganUnitId",
                table: "OrganPost",
                column: "OrganUnitId",
                principalSchema: "ivm",
                principalTable: "OrganUnits",
                principalColumn: "Id");
        }
    }
}
