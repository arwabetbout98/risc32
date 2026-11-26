`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/05/2026 06:57:48 AM
// Design Name: 
// Module Name: IF_ID_REG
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


module IF_ID_REG(
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        flush,
        // entrées : viennent de l'étage IF
    input  logic [31:0] if_pc,
    input  logic [31:0] if_pc_plus4,
    input  logic [31:0] if_instr,
       // sorties : vont vers l'étage ID
    output logic [31:0] id_pc,
    output logic [31:0] id_pc_plus4,
    output logic [31:0] id_instr
    );
    localparam logic [31:0] NOP = 32'h0000_0013;   // addi x0, x0, 0
    always_ff @(posedge clk) begin
        if (rst || flush) begin
            id_pc       <= 32'h0000_0000;
            id_pc_plus4 <= 32'h0000_0000;
            id_instr    <= NOP;
        end
        else if (!stall) begin
            id_pc       <= if_pc;
            id_pc_plus4 <= if_pc_plus4;
            id_instr    <= if_instr;
        end
        // stall = 1 : rien n'est écrit, le contenu est gardé
    end
endmodule
