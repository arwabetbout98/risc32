`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/06/2026 06:42:44 PM
// Design Name: 
// Module Name: Hazard_unit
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


module Hazard_unit(
    input  logic [4:0] id_rs1,
    input  logic [4:0] id_rs2,
    input  logic       ex_MemRead,
    input  logic [4:0] ex_rd,
    output logic       stall
    );
    assign stall = ex_MemRead && (ex_rd != 5'd0)&& ((ex_rd == id_rs1) || (ex_rd == id_rs2));  // ③ même registre
endmodule
