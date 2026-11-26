`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 09:00:10 AM
// Design Name: 
// Module Name: Mux_3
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


module mux3 #(
    parameter int WIDTH = 32               // nombre de bits, 32 par défaut
)(
    input  logic [WIDTH-1:0] in0,          // choisie quand sel = 00
    input  logic [WIDTH-1:0] in1,          // choisie quand sel = 01
    input  logic [WIDTH-1:0] in2,          // choisie quand sel = 10
    input  logic [1:0]       sel,          // 2 bits : 3 choix
    output logic [WIDTH-1:0] out
);

    always_comb begin
        case (sel)
            2'b00:   out = in0;
            2'b01:   out = in1;
            2'b10:   out = in2;
            default: out = in0;            // sel = 11 : jamais utilisé
        endcase
    end

endmodule
