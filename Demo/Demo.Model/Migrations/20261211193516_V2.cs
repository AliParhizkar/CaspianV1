using System;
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
                name: "FK_Cities_Users_UpsertUserId",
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
                name: "FK_Meetings_Users_UserId",
                schema: "demo",
                table: "Meetings");

            migrationBuilder.DropForeignKey(
                name: "FK_Orders_PersianDatesTable_Date",
                schema: "demo",
                table: "Orders");

            migrationBuilder.DropForeignKey(
                name: "FK_Provinces_Countries _CountryId",
                schema: "demo",
                table: "Provinces");

            migrationBuilder.DropIndex(
                name: "IX_Orders_Date",
                schema: "demo",
                table: "Orders");

            migrationBuilder.DropIndex(
                name: "IX_Meetings_UserId",
                schema: "demo",
                table: "Meetings");

            migrationBuilder.DropIndex(
                name: "IX_Cities_UpsertUserId",
                schema: "demo",
                table: "Cities");

            migrationBuilder.DropPrimaryKey(
                name: "PK_Countries ",
                schema: "demo",
                table: "Countries ");

            migrationBuilder.DropIndex(
                name: "IX_Countries _UpsertUserId",
                schema: "demo",
                table: "Countries ");

            migrationBuilder.RenameTable(
                name: "Countries ",
                schema: "demo",
                newName: "Countries",
                newSchema: "demo");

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

            migrationBuilder.CreateTable(
                name: "Students",
                schema: "demo",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    StudentNumber = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: true),
                    FirstName = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    LastName = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    Gender = table.Column<byte>(type: "tinyint", nullable: false),
                    BirthDate = table.Column<DateOnly>(type: "date", nullable: false),
                    Email = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    CityId = table.Column<int>(type: "int", nullable: false),
                    Level = table.Column<byte>(type: "tinyint", nullable: false),
                    Gpa = table.Column<decimal>(type: "decimal(3,2)", precision: 3, scale: 2, nullable: false),
                    Activities = table.Column<byte>(type: "tinyint", nullable: false),
                    HasScholarship = table.Column<bool>(type: "bit", nullable: false),
                    Photo = table.Column<byte[]>(type: "varbinary(max)", nullable: true),
                    Notes = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    UpsertDate = table.Column<DateTime>(type: "datetime2(2)", precision: 2, nullable: false),
                    UpsertUserId = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Students", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Students_Cities_CityId",
                        column: x => x.CityId,
                        principalSchema: "demo",
                        principalTable: "Cities",
                        principalColumn: "Id");
                });

            migrationBuilder.CreateIndex(
                name: "IX_Students_CityId",
                schema: "demo",
                table: "Students",
                column: "CityId");

            migrationBuilder.AddForeignKey(
                name: "FK_Cities_Countries_CountryId",
                schema: "demo",
                table: "Cities",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries",
                principalColumn: "Id");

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

            migrationBuilder.DropTable(
                name: "Students",
                schema: "demo");

            migrationBuilder.DropPrimaryKey(
                name: "PK_Countries",
                schema: "demo",
                table: "Countries");

            migrationBuilder.RenameTable(
                name: "Countries",
                schema: "demo",
                newName: "Countries ",
                newSchema: "demo");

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

            migrationBuilder.CreateIndex(
                name: "IX_Orders_Date",
                schema: "demo",
                table: "Orders",
                column: "Date");

            migrationBuilder.CreateIndex(
                name: "IX_Meetings_UserId",
                schema: "demo",
                table: "Meetings",
                column: "UserId");

            migrationBuilder.CreateIndex(
                name: "IX_Cities_UpsertUserId",
                schema: "demo",
                table: "Cities",
                column: "UpsertUserId");

            migrationBuilder.CreateIndex(
                name: "IX_Countries _UpsertUserId",
                schema: "demo",
                table: "Countries ",
                column: "UpsertUserId");

            migrationBuilder.AddForeignKey(
                name: "FK_Cities_Countries _CountryId",
                schema: "demo",
                table: "Cities",
                column: "CountryId",
                principalSchema: "demo",
                principalTable: "Countries ",
                principalColumn: "Id");

            migrationBuilder.AddForeignKey(
                name: "FK_Cities_Users_UpsertUserId",
                schema: "demo",
                table: "Cities",
                column: "UpsertUserId",
                principalSchema: "cmn",
                principalTable: "Users",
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
                name: "FK_Meetings_Users_UserId",
                schema: "demo",
                table: "Meetings",
                column: "UserId",
                principalSchema: "cmn",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);

            migrationBuilder.AddForeignKey(
                name: "FK_Orders_PersianDatesTable_Date",
                schema: "demo",
                table: "Orders",
                column: "Date",
                principalSchema: "cmn",
                principalTable: "PersianDatesTable",
                principalColumn: "Date",
                onDelete: ReferentialAction.Cascade);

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
