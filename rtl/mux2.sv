`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/04/2026 09:11:52 PM
// Design Name: 
// Module Name: mux2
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


module mux2 #(
    parameter int WIDTH = 32           // nombre de bits, 32 par défaut
)(
    input  logic [WIDTH-1:0] in0,      // choisie quand sel = 0
    input  logic [WIDTH-1:0] in1,      // choisie quand sel = 1
    input  logic             sel,
    output logic [WIDTH-1:0] out
    );
    assign out = sel ? in1 : in0;
endmodule
