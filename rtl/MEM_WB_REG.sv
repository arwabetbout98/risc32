`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/12/2026 08:58:51 AM
// Design Name: 
// Module Name: MEM_WB_REG
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module MEM_WB_REG(
    input  logic        clk,
    input  logic        rst,

    // ---------- entrées : depuis l'étage MEM ----------
    input  logic [31:0] mem_alu_result,
    input  logic [31:0] mem_load_data,
    input  logic [31:0] mem_pc_plus4,
    input  logic [4:0]  mem_rd,
    input  logic        mem_RegWrite,
    input  logic [1:0]  mem_WbSel,
    input  logic        mem_Halt,

    // ---------- sorties : vers l'étage WB ----------
    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_load_data,
    output logic [31:0] wb_pc_plus4,
    output logic [4:0]  wb_rd,
    output logic        wb_RegWrite,
    output logic [1:0]  wb_WbSel,
    output logic        wb_Halt
    );
    always_ff @(posedge clk) begin
        if (rst) begin
            // reset : tout à zéro (RegWrite = 0 → aucune écriture)
            wb_alu_result <= 32'b0;
            wb_load_data  <= 32'b0;
            wb_pc_plus4   <= 32'b0;
            wb_rd         <= 5'b0;
            wb_RegWrite   <= 1'b0;
            wb_WbSel      <= 2'b0;
            wb_Halt       <= 1'b0;
        end else begin
            // fonctionnement normal : on recopie MEM vers WB
            wb_alu_result <= mem_alu_result;
            wb_load_data  <= mem_load_data;
            wb_pc_plus4   <= mem_pc_plus4;
            wb_rd         <= mem_rd;
            wb_RegWrite   <= mem_RegWrite;
            wb_WbSel      <= mem_WbSel;
            wb_Halt       <= mem_Halt;
        end
    end

endmodule
