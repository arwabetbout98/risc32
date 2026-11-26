`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 06:12:24 PM
// Design Name: 
// Module Name: forwarding_unit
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

module forwarding_unit (
    // ---- registres lus par l'instruction en EX (sorties de ID/EX) ----
    input  logic [4:0] ex_rs1,
    input  logic [4:0] ex_rs2,

    // ---- instruction en MEM, juste devant (sorties de EX/MEM) ----
    input  logic [4:0] mem_rd,
    input  logic       mem_RegWrite,

    // ---- instruction en WB, 2 places devant (sorties de MEM/WB) ----
    input  logic [4:0] wb_rd,
    input  logic       wb_RegWrite,

    // ---- vers les muxes fwd A et fwd B ----
    output logic [1:0] ForwardA,       // d'où prendre rs1
    output logic [1:0] ForwardB        // d'où prendre rs2
);

    always_comb begin
        // ---- ForwardA : d'où prendre rs1 ----
        if (mem_RegWrite && (mem_rd != 5'd0) && (mem_rd == ex_rs1))
            ForwardA = 2'b01;                         // de MEM (le plus récent)
        else if (wb_RegWrite && (wb_rd != 5'd0) && (wb_rd == ex_rs1))
            ForwardA = 2'b10;                         // de WB
        else
            ForwardA = 2'b00;                         // valeur lue en ID

        // ---- ForwardB : d'où prendre rs2 (même règle) ----
        if (mem_RegWrite && (mem_rd != 5'd0) && (mem_rd == ex_rs2))
            ForwardB = 2'b01;                         // de MEM
        else if (wb_RegWrite && (wb_rd != 5'd0) && (wb_rd == ex_rs2))
            ForwardB = 2'b10;                         // de WB
        else
            ForwardB = 2'b00;                         // valeur lue en ID
    end

endmodule
