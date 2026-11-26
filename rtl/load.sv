`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/12/2026 08:38:26 AM
// Design Name: 
// Module Name: load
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


module load(
    input  logic [31:0] dout,       // entrée 1 : case entière lue dans la DMEM
    input  logic [1:0]  addr_low,   // entrée 2 : addr[1:0], quel octet dans la case
    input  logic [2:0]  funct3,     // entrée 3 : quel load (lb, lh, lw, lbu, lhu)
    output logic [31:0] load_data   // sortie   : valeur finale pour le registre
    );

    logic [7:0]  byte_sel;   // fil interne : l'octet choisi
    logic [15:0] half_sel;   // fil interne : le demi-mot choisi
    
        // =====================================================
    // 1. Choisir l'octet selon addr[1:0]ans le cas d une seule 1 octet
    // =====================================================
    always_comb begin
        case (addr_low)
            2'b00:   byte_sel = dout[7:0];     // octet 0
            2'b01:   byte_sel = dout[15:8];    // octet 1
            2'b10:   byte_sel = dout[23:16];   // octet 2
            default: byte_sel = dout[31:24];   // octet 3
        endcase
    end
        // =====================================================
    // 2. Choisir le demi-mot selon addr[1]
    // =====================================================
    assign half_sel = addr_low[1] ? dout[31:16] : dout[15:0];
        // =====================================================
    // 3. Compléter jusqu'à 32 bits selon le load
    // =====================================================
    always_comb begin
        case (funct3)
            3'b000:  load_data = {{24{byte_sel[7]}},  byte_sel};  // lb  : signe
            3'b001:  load_data = {{16{half_sel[15]}}, half_sel};  // lh  : signe
            3'b100:  load_data = {24'b0,              byte_sel};  // lbu : zéros
            3'b101:  load_data = {16'b0,              half_sel};  // lhu : zéros
            default: load_data = dout;                            // lw  : tel quel
        endcase
    end
    endmodule
    
    
    
    
    