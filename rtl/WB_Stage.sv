`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/12/2026 09:42:20 AM
// Design Name: 
// Module Name: WB_Stage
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


module WB_Stage(
  // ---------- depuis MEM/WB ----------
    input  logic [31:0] wb_alu_result,
    input  logic [31:0] wb_load_data,
    input  logic [31:0] wb_pc_plus4,
    input  logic [1:0]  wb_WbSel,
    input  logic        wb_Halt,
    input  logic [4:0]  wb_rd_in,        // traverse l'étage
    input  logic        wb_RegWrite_in,  // traverse l'étage

    // ---------- les 4 sorties du schéma ----------
    output logic [31:0] wb_data,         // valeur à écrire dans rd
    output logic [4:0]  wb_rd,           // quel registre écrire
    output logic        wb_RegWrite,     // faut-il écrire ?
    output logic        halt             // 1 = programme terminé
    );
    // =====================================================
    // 1. Mux WbSel : quelle valeur écrire dans rd ?
    // =====================================================
    mux3 #(.WIDTH(32)) u_wb_mux (
        .in0 (wb_alu_result),   // 00 : résultat ALU
        .in1 (wb_load_data),    // 01 : donnée lue en mémoire
        .in2 (wb_pc_plus4),     // 10 : adresse de retour
        .sel (wb_WbSel),
        .out (wb_data)
    );
        // =====================================================
    // 2. Les fils qui traversent l'étage
    // =====================================================
    assign wb_rd       = wb_rd_in;
    assign wb_RegWrite = wb_RegWrite_in;
    assign halt        = wb_Halt;

endmodule
