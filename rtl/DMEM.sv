`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/11/2026 10:28:29 AM
// Design Name: 
// Module Name: DMEM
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


module DMEM(
    input  logic        clk,
    input  logic        MemWrite,  // 1 = store (écrire), 0 = pas d'écriture
    input  logic [2:0]  funct3,    // quel store : 000 sb, 001 sh, 010 sw
    input  logic [31:0] addr,      // adresse = rs1 + imm (alu_result)
    input  logic [31:0] wd,        // valeur à écrire = rs2
    output logic [31:0] dout       // case lue (vers Load extend)

    );
        // =====================================================
    // 1. Le tableau : 1024 cases de 4 octets = 4 Ko
    // =====================================================
    logic [31:0] mem [0:1023];

    logic [3:0]  be;      // quels octets de la case écrire (1 bit par octet)
    logic [31:0] wdata;   // valeur placée en face des octets

    // Au départ, toute la mémoire vaut 0 (pour la simulation)
    initial begin
        for (int i = 0; i < 1024; i++)
            mem[i] = 32'b0;
    end
        // =====================================================
    // 2. Lecture : combinatoire, la case entière
    //    addr[11:2] = numéro de la case (adresse ÷ 4)
    // =====================================================
    assign dout = mem[addr[11:2]];
    
        // =====================================================
    // 3. Préparer l'écriture : be (OÙ) et wdata (QUOI)
    //    addr[1:0] = position de l'octet dans la case
    // =====================================================
    always_comb begin
        case (funct3[1:0])
            2'b00: begin                              // sb : 1 octet
                be    = 4'b0001 << addr[1:0];         // le 1 va sur l'octet visé
                wdata = {4{wd[7:0]}};                 // octet du bas recopié 4 fois
            end
            2'b01: begin                              // sh : 2 octets
                be    = addr[1] ? 4'b1100 : 4'b0011;  // moitié haute ou basse
                wdata = {2{wd[15:0]}};                // 2 octets du bas recopiés 2 fois
            end
            default: begin                            // sw : 4 octets
                be    = 4'b1111;                      // toute la case
                wdata = wd;
            end
        endcase
    end
        // =====================================================
    // 4. Écriture : au front montant, seulement si store,
    //    et seulement les octets dont be = 1
    // =====================================================
    always_ff @(posedge clk) begin
        if (MemWrite) begin
            if (be[0]) mem[addr[11:2]][7:0]   <= wdata[7:0];    // octet 0
            if (be[1]) mem[addr[11:2]][15:8]  <= wdata[15:8];   // octet 1
            if (be[2]) mem[addr[11:2]][23:16] <= wdata[23:16];  // octet 2
            if (be[3]) mem[addr[11:2]][31:24] <= wdata[31:24];  // octet 3
        end
    end

endmodule

