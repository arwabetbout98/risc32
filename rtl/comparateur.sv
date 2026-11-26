`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 09:31:57 AM
// Design Name: 
// Module Name: comparateur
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


module comparateur(
    input  logic [31:0] a,          // rs1 (après forwarding)
    input  logic [31:0] b,          // rs2 (après forwarding)
    input  logic [2:0]  funct3,     // type de branchement
    output logic        cmp         // 1 = condition vraie
);

    always_comb begin
        case (funct3)
            3'b000:  cmp = (a == b);                       // beq
            3'b001:  cmp = (a != b);                       // bne
            3'b100:  cmp = ($signed(a) <  $signed(b));     // blt  (signé)
            3'b101:  cmp = ($signed(a) >= $signed(b));     // bge  (signé)
            3'b110:  cmp = (a <  b);                       // bltu (non signé)
            3'b111:  cmp = (a >= b);                       // bgeu (non signé)
            default: cmp = 1'b0;                           // pas un branchement
        endcase
    end

endmodule
