`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/11/2026 06:39:25 AM
// Design Name: 
// Module Name: EX_MEM_REG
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

module EX_MEM_REG (
    input  logic        clk,
    input  logic        rst,

    // ---------- entrées : données (étage EX) ----------
    input  logic [31:0] ex_alu_result,
    input  logic [31:0] ex_rs2_data,      // fwd_rd2 : donnée à écrire pour un store
    input  logic [31:0] ex_pc_plus4,
    input  logic [4:0]  ex_rd,
    input  logic [2:0]  ex_funct3,

    // ---------- entrées : contrôle ----------
    input  logic        ex_RegWrite,
    input  logic        ex_MemRead,
    input  logic        ex_MemWrite,
    input  logic [1:0]  ex_WbSel,
    input  logic        ex_Halt,

    // ---------- sorties : données (étage MEM) ----------
    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_rs2_data,
    output logic [31:0] mem_pc_plus4,
    output logic [4:0]  mem_rd,
    output logic [2:0]  mem_funct3,

    // ---------- sorties : contrôle ----------
    output logic        mem_RegWrite,
    output logic        mem_MemRead,
    output logic        mem_MemWrite,
    output logic [1:0]  mem_WbSel,
    output logic        mem_Halt
);

    always_ff @(posedge clk) begin
        if (rst) begin
            // ---- reset : contrôle à 0 (bulle) ----
            mem_RegWrite   <= 1'b0;
            mem_MemRead    <= 1'b0;
            mem_MemWrite   <= 1'b0;
            mem_WbSel      <= 2'b00;
            mem_Halt       <= 1'b0;

            // ---- données à 0 (pas obligatoire, mais plus propre) ----
            mem_alu_result <= 32'b0;
            mem_rs2_data   <= 32'b0;
            mem_pc_plus4   <= 32'b0;
            mem_rd         <= 5'b0;
            mem_funct3     <= 3'b0;
        end
        else begin
            // ---- cas normal : on copie tout ----
            mem_RegWrite   <= ex_RegWrite;
            mem_MemRead    <= ex_MemRead;
            mem_MemWrite   <= ex_MemWrite;
            mem_WbSel      <= ex_WbSel;
            mem_Halt       <= ex_Halt;

            mem_alu_result <= ex_alu_result;
            mem_rs2_data   <= ex_rs2_data;
            mem_pc_plus4   <= ex_pc_plus4;
            mem_rd         <= ex_rd;
            mem_funct3     <= ex_funct3;
        end
    end

endmodule
