`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 08:10:44 AM
// Design Name: 
// Module Name: ID_EX_REG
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

module ID_EX_REG (
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        flush,

    // ---------- entrées : données (étage ID) ----------
    input  logic [31:0] id_pc,
    input  logic [31:0] id_pc_plus4,
    input  logic [31:0] id_rd1,
    input  logic [31:0] id_rd2,
    input  logic [31:0] id_imm,
    input  logic [4:0]  id_rd,
    input  logic [4:0]  id_rs1,
    input  logic [4:0]  id_rs2,
    input  logic [2:0]  id_funct3,

    // ---------- entrées : contrôle (Control) ----------
    input  logic        id_RegWrite,
    input  logic [1:0]  id_AluSrcA,
    input  logic        id_AluSrcB,
    input  logic [3:0]  id_AluCtrl,
    input  logic        id_MemRead,
    input  logic        id_MemWrite,
    input  logic [1:0]  id_WbSel,
    input  logic        id_Branch,
    input  logic        id_Jal,
    input  logic        id_Jalr,
    input  logic        id_Halt,

    // ---------- sorties : données (étage EX) ----------
    output logic [31:0] ex_pc,
    output logic [31:0] ex_pc_plus4,
    output logic [31:0] ex_rd1,
    output logic [31:0] ex_rd2,
    output logic [31:0] ex_imm,
    output logic [4:0]  ex_rd,
    output logic [4:0]  ex_rs1,
    output logic [4:0]  ex_rs2,
    output logic [2:0]  ex_funct3,

    // ---------- sorties : contrôle ----------
    output logic        ex_RegWrite,
    output logic [1:0]  ex_AluSrcA,
    output logic        ex_AluSrcB,
    output logic [3:0]  ex_AluCtrl,
    output logic        ex_MemRead,
    output logic        ex_MemWrite,
    output logic [1:0]  ex_WbSel,
    output logic        ex_Branch,
    output logic        ex_Jal,
    output logic        ex_Jalr,
    output logic        ex_Halt
);

    always_ff @(posedge clk) begin
        if (rst || flush || stall) begin
            // ---- bulle : tous les signaux de contrôle à 0 ----
            ex_RegWrite <= 1'b0;
            ex_AluSrcA  <= 2'b00;
            ex_AluSrcB  <= 1'b0;
            ex_AluCtrl  <= 4'b0000;
            ex_MemRead  <= 1'b0;
            ex_MemWrite <= 1'b0;
            ex_WbSel    <= 2'b00;
            ex_Branch   <= 1'b0;
            ex_Jal      <= 1'b0;
            ex_Jalr     <= 1'b0;
            ex_Halt     <= 1'b0;

            // ---- données à 0 (pas obligatoire, mais plus propre) ----
            ex_pc       <= 32'b0;
            ex_pc_plus4 <= 32'b0;
            ex_rd1      <= 32'b0;
            ex_rd2      <= 32'b0;
            ex_imm      <= 32'b0;
            ex_rd       <= 5'b0;
            ex_rs1      <= 5'b0;
            ex_rs2      <= 5'b0;
            ex_funct3   <= 3'b0;
        end
        else begin
            // ---- cas normal : on copie tout ----
            ex_RegWrite <= id_RegWrite;
            ex_AluSrcA  <= id_AluSrcA;
            ex_AluSrcB  <= id_AluSrcB;
            ex_AluCtrl  <= id_AluCtrl;
            ex_MemRead  <= id_MemRead;
            ex_MemWrite <= id_MemWrite;
            ex_WbSel    <= id_WbSel;
            ex_Branch   <= id_Branch;
            ex_Jal      <= id_Jal;
            ex_Jalr     <= id_Jalr;
            ex_Halt     <= id_Halt;

            ex_pc       <= id_pc;
            ex_pc_plus4 <= id_pc_plus4;
            ex_rd1      <= id_rd1;
            ex_rd2      <= id_rd2;
            ex_imm      <= id_imm;
            ex_rd       <= id_rd;
            ex_rs1      <= id_rs1;
            ex_rs2      <= id_rs2;
            ex_funct3   <= id_funct3;
        end
    end
    

endmodule
