using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace TerenOs.Api.Migrations
{
    /// <inheritdoc />
    public partial class SyncTimeslotAndReservationModels : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "IsAvailable",
                table: "Courts",
                newName: "Active");

            migrationBuilder.AddColumn<bool>(
                name: "Active",
                table: "Timeslots",
                type: "tinyint(1)",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "CourtId",
                table: "Timeslots",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateIndex(
                name: "IX_Timeslots_CourtId",
                table: "Timeslots",
                column: "CourtId");

            migrationBuilder.AddForeignKey(
                name: "FK_Timeslots_Courts_CourtId",
                table: "Timeslots",
                column: "CourtId",
                principalTable: "Courts",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Timeslots_Courts_CourtId",
                table: "Timeslots");

            migrationBuilder.DropIndex(
                name: "IX_Timeslots_CourtId",
                table: "Timeslots");

            migrationBuilder.DropColumn(
                name: "Active",
                table: "Timeslots");

            migrationBuilder.DropColumn(
                name: "CourtId",
                table: "Timeslots");

            migrationBuilder.RenameColumn(
                name: "Active",
                table: "Courts",
                newName: "IsAvailable");
        }
    }
}
