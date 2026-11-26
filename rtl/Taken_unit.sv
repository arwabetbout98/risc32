`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 09:38:13 AM
// Design Name: 
// Module Name: Taken_unit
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


module Taken_unit(
    input  logic Branch,     // c'est un branchement (beq, bne…)
    input  logic Jal,        // c'est un jal
    input  logic Jalr,       // c'est un jalr
    input  logic cmp,        // condition du branchement vraie (de Compare)
    output logic taken       // 1 = on saute
);

    assign taken = Jal | Jalr | (Branch & cmp);

endmodule