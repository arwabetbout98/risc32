`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/06/2026 06:47:51 PM
// Design Name: 
// Module Name: Regfile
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


module Regfile(
    input  logic        clk,

    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    output logic [31:0] rd1,
    output logic [31:0] rd2,

    // écriture (étage WB)
    input  logic        we,
    input  logic [4:0]  wa,
    input  logic [31:0] wd
    );
        // ---- les 32 registres de 32 bits ----
    logic [31:0] regs [0:31];
        // ---- au démarrage de la simulation : tous les registres à 0 ----
    initial begin
        for (int i = 0; i < 32; i++)
            regs[i] = 32'b0;
    end
        // ---- écriture : au front montant, si we = 1 et pas x0 ----
    always_ff @(posedge clk) begin
        if (we && wa != 5'd0)
            regs[wa] <= wd;
    end
    
    // ---- lecture du 1er registre ----
    always_comb begin
        if (rs1 == 5'd0)
            rd1 = 32'b0;                 // x0 vaut toujours 0
        else if (we && wa == rs1)
            rd1 = wd;                    // write-first : la nouvelle valeur
        else
            rd1 = regs[rs1];             // la valeur rangée
    end
        always_comb begin
        if (rs2 == 5'd0)
            rd2 = 32'b0;
        else if (we && wa == rs2)
            rd2 = wd;
        else
            rd2 = regs[rs2];
    end
endmodule
