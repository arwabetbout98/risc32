`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/04/2026 08:37:43 PM
// Design Name: 
// Module Name: pc_reg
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


module pc_reg(
    input  logic        clk,
    input  logic        rst,
    input  logic        en,
    input  logic [31:0] next_pc,
    output logic [31:0] pc_s
    );
     always_ff @(posedge clk) begin
        if (rst)
            pc_s <= 32'h0000_0000;
        else if (en)
            pc_s <= next_pc;
    end

endmodule
