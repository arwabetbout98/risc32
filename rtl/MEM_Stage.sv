`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/12/2026 09:04:30 AM
// Design Name: 
// Module Name: MEM_Stage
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


module MEM_Stage(
    input  logic        clk,
    input  logic        rst,

    // ---------- depuis EX/MEM : données ----------
    input  logic [31:0] mem_alu_result,   // résultat ALU ou adresse mémoire
    input  logic [31:0] mem_rs2_data,     // donnée à écrire (store)
    input  logic [31:0] mem_pc_plus4,
    input  logic [4:0]  mem_rd,
    input  logic [2:0]  mem_funct3,       // taille du load / store

    // ---------- depuis EX/MEM : contrôle ----------
    input  logic        mem_RegWrite,
    input  logic        mem_MemWrite,
    input  logic [1:0]  mem_WbSel,
    input  logic        mem_Halt,

    // ---------- vers EX : forwarding ----------
    output logic [31:0] mem_fwd_data,

    // ---------- vers WB : sorties de MEM/WB ----------
    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_load_data,
    output logic [31:0] wb_pc_plus4,
    output logic [4:0]  wb_rd,
    output logic        wb_RegWrite,
    output logic [1:0]  wb_WbSel,
    output logic        wb_Halt
    );
        // =====================================================
    // Les fils internes de l'étage
    // =====================================================
    logic [31:0] dout;        // DMEM → Load extend
    logic [31:0] load_data;   // Load extend → MEM/WB
    
        // =====================================================
    // 1. Mux mem_fwd_data : valeur transmise à EX
    //    WbSel[1] = 1 seulement pour jal / jalr (WbSel = 10)
    // =====================================================
    mux2 #(.WIDTH(32)) u_fwd_mux (
        .in0 (mem_alu_result),   // 0 : add, addi, lui...
        .in1 (mem_pc_plus4),     // 1 : jal, jalr
        .sel (mem_WbSel[1]),
        .out (mem_fwd_data)
    );
     // =====================================================
    // 2. DMEM : lecture (toujours) et écriture (store)
    // =====================================================
    DMEM u_dmem (
        .clk      (clk),
        .MemWrite (mem_MemWrite),
        .funct3   (mem_funct3),
        .addr     (mem_alu_result),
        .wd       (mem_rs2_data),
        .dout     (dout)
    );
        // =====================================================
    // 3. Load extend : choisir le morceau et compléter à 32 bits
    // =====================================================
    load u_load (
        .dout      (dout),
        .addr_low  (mem_alu_result[1:0]),   // branche addr[1:0] du schéma
        .funct3    (mem_funct3),
        .load_data (load_data)
    );
        // =====================================================
    // 4. Registre MEM/WB : ranger pour l'étage WB
    // =====================================================
    MEM_WB_REG u_mem_wb (
        .clk            (clk),
        .rst            (rst),

        .mem_alu_result (mem_alu_result),
        .mem_load_data  (load_data),
        .mem_pc_plus4   (mem_pc_plus4),
        .mem_rd         (mem_rd),
        .mem_RegWrite   (mem_RegWrite),
        .mem_WbSel      (mem_WbSel),
        .mem_Halt       (mem_Halt),

        .wb_alu_result  (wb_alu_result),
        .wb_load_data   (wb_load_data),
        .wb_pc_plus4    (wb_pc_plus4),
        .wb_rd          (wb_rd),
        .wb_RegWrite    (wb_RegWrite),
        .wb_WbSel       (wb_WbSel),
        .wb_Halt        (wb_Halt)
    );
endmodule
