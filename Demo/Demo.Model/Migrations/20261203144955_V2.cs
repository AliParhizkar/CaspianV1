using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Demo.Model.Migrations
{
    /// <inheritdoc />
    public partial class V2 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Cities_Countries _CountryId",
                schema: "demo",
                table: "Cities");

            migrationBuilder.DropForeignKey(
                name: "FK_Countries _Users_UpsertUserId",
                schema: "demo",
                table: "Countries ");

            migrationBuilder.DropForeignKey(
                name: "FK_IdentificationDetails_Countries _BirthCountryId",
                schema: "demo",
                table: "IdentificationDetails");

            migrationBuilder.DropForeignKey(
                name: "FK_IdentificationDetails_Countries _RegCountryId",
                schema: "demo",
                table: "IdentificationDetails");

            migrationBuilder.DropForeignKey(
                name: "FK_Provinces_Countries _CountryId",
                schema: "demo",
                table: "Provinces");

            migrationBuilder.DropPrimaryKey(
                name: "PK_Countries ",
                schema: "demo",
                table: "Countries ");

            migrationBuilder.RenameTable(
                name: "Countries ",
                schema: "demo",
                newName: "Countries",
                newSchema: "demo");

            migrationBuilder.RenameIndex(
                name: "IX_Countries _UpsertUserId",
                schema: "demo",
                table: "Countries",
                newName: "IX_Countries_UpsertUserId");

            migrationBuilder.AlterColumn<string>(
                name: "CustomerName",
                schema: "demo",
                table: "Customers",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: true,
                computedColumnSql: "(case when [CustomerType]=(0) then ([FName]+' ')+[LName] else [CompanyName] end)",
                oldClrType: typeof(string),
                oldType: "nvarchar(50)",
                oldMaxLength: 50,
                oldNullable: true,
                oldComputedColumnSql: "(case when [CustomerType]=(1) then ([FName]+' ')+[LName] else [CompanyName] end)");

            migrationBuilder.AddPrimaryKey(
                name: "PK_Countries",
                schema: "demo",
                table: "Countries",
                column: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Cities_Countries_CountryId",
                schema: "demo",
                table: "Cities",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Countries_Users_UpsertUserId",
                schema: "demo",
                table: "Countries",
                column: "UpsertUserId",
                principalSchema: "cmn",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);

            migrationBuilder.AddForeignKey(
                name: "FK_IdentificationDetails_Countries_BirthCountryId",
                schema: "demo",
                table: "IdentificationDetails",
                column: "BirthCountryId",
                principalSchema: "demo",
                principalTable: "Countries",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_IdentificationDetails_Countries_RegCountryId",
                schema: "demo",
                table: "IdentificationDetails",
                column: "RegCountryId",
                principalSchema: "demo",
                principalTable: "Countries",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Provinces_Countries_CountryId",
                schema: "demo",
                table: "Provinces",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries",
                principalColumn: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Cities_Countries_CountryId",
                schema: "demo",
                table: "Cities");

            migrationBuilder.DropForeignKey(
                name: "FK_Countries_Users_UpsertUserId",
                schema: "demo",
                table: "Countries");

            migrationBuilder.DropForeignKey(
                name: "FK_IdentificationDetails_Countries_BirthCountryId",
                schema: "demo",
                table: "IdentificationDetails");

            migrationBuilder.DropForeignKey(
                name: "FK_IdentificationDetails_Countries_RegCountryId",
                schema: "demo",
                table: "IdentificationDetails");

            migrationBuilder.DropForeignKey(
                name: "FK_Provinces_Countries_CountryId",
                schema: "demo",
                table: "Provinces");

            migrationBuilder.DropPrimaryKey(
                name: "PK_Countries",
                schema: "demo",
                table: "Countries");

            migrationBuilder.RenameTable(
                name: "Countries",
                schema: "demo",
                newName: "Countries ",
                newSchema: "demo");

            migrationBuilder.RenameIndex(
                name: "IX_Countries_UpsertUserId",
                schema: "demo",
                table: "Countries ",
                newName: "IX_Countries _UpsertUserId");

            migrationBuilder.AlterColumn<string>(
                name: "CustomerName",
                schema: "demo",
                table: "Customers",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: true,
                computedColumnSql: "(case when [CustomerType]=(1) then ([FName]+' ')+[LName] else [CompanyName] end)",
                oldClrType: typeof(string),
                oldType: "nvarchar(50)",
                oldMaxLength: 50,
                oldNullable: true,
                oldComputedColumnSql: "(case when [CustomerType]=(0) then ([FName]+' ')+[LName] else [CompanyName] end)");

            migrationBuilder.AddPrimaryKey(
                name: "PK_Countries ",
                schema: "demo",
                table: "Countries ",
                column: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Cities_Countries _CountryId",
                schema: "demo",
                table: "Cities",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries ",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Countries _Users_UpsertUserId",
                schema: "demo",
                table: "Countries ",
                column: "UpsertUserId",
                principalSchema: "cmn",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);

            migrationBuilder.AddForeignKey(
                name: "FK_IdentificationDetails_Countries _BirthCountryId",
                schema: "demo",
                table: "IdentificationDetails",
                column: "BirthCountryId",
                principalSchema: "demo",
                principalTable: "Countries ",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_IdentificationDetails_Countries _RegCountryId",
                schema: "demo",
                table: "IdentificationDetails",
                column: "RegCountryId",
                principalSchema: "demo",
                principalTable: "Countries ",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Provinces_Countries _CountryId",
                schema: "demo",
                table: "Provinces",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries ",
                principalColumn: "Id");
        }
    }
}
