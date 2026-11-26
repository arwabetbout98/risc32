`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/04/2026 09:32:30 PM
// Design Name: 
// Module Name: IMEM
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


module IMEM #(
    parameter int    DEPTH     = 1024,
    parameter string INIT_FILE = "program.mem"
)(
    input  logic [31:0] addr,
    output logic [31:0] instr
);
// le tableau : DEPTH cases de 32 bits
    logic [31:0] mem [0:DEPTH-1];
    // au démarrage de la simulation : remplir la mémoire
    initial begin
        for (int i = 0; i < DEPTH; i++)
            mem[i] = 32'h0000_0013;              // toutes les cases = nop
        $readmemh(INIT_FILE, mem);               // puis charger le programme
    end
    assign instr = mem[addr[11:2]];
endmodule
