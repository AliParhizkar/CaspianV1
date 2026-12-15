using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Demo.Model.Migrations
{
    /// <inheritdoc />
    public partial class V3 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "FieldOfStudyId",
                schema: "demo",
                table: "Students",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateTable(
                name: "FieldsOfStudy",
                schema: "demo",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Code = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false),
                    Description = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_FieldsOfStudy", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Students_FieldOfStudyId",
                schema: "demo",
                table: "Students",
                column: "FieldOfStudyId");

            migrationBuilder.AddForeignKey(
                name: "FK_Students_FieldsOfStudy_FieldOfStudyId",
                schema: "demo",
                table: "Students",
                column: "FieldOfStudyId",
                principalSchema: "demo",
                principalTable: "FieldsOfStudy",
                principalColumn: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Students_FieldsOfStudy_FieldOfStudyId",
                schema: "demo",
                table: "Students");

            migrationBuilder.DropTable(
                name: "FieldsOfStudy",
                schema: "demo");

            migrationBuilder.DropIndex(
                name: "IX_Students_FieldOfStudyId",
                schema: "demo",
                table: "Students");

            migrationBuilder.DropColumn(
                name: "FieldOfStudyId",
                schema: "demo",
                table: "Students");
        }
    }
}
