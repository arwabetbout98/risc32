`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 08:16:12 AM
// Design Name: 
// Module Name: ID_Stage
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


module ID_Stage (
    input  logic        clk,
    input  logic        rst,
    input  logic        flush,          // de EX : saut pris

    // ---- depuis IF/ID ----
    input  logic [31:0] id_pc,
    input  logic [31:0] id_pc_plus4,
    input  logic [31:0] id_instr,

    // ---- depuis WB : écriture dans le Regfile ----
    input  logic        wb_RegWrite,
    input  logic [4:0]  wb_rd,
    input  logic [31:0] wb_data,

    // ---- vers IF ----
    output logic        stall,

    // ---- vers EX : données ----
    output logic [31:0] ex_pc,
    output logic [31:0] ex_pc_plus4,
    output logic [31:0] ex_rd1,
    output logic [31:0] ex_rd2,
    output logic [31:0] ex_imm,
    output logic [4:0]  ex_rd,
    output logic [4:0]  ex_rs1,
    output logic [4:0]  ex_rs2,
    output logic [2:0]  ex_funct3,

    // ---- vers EX : contrôle ----
    output logic        ex_RegWrite,
    output logic [1:0]  ex_AluSrcA,
    output logic        ex_AluSrcB,
    output logic [3:0]  ex_AluCtrl,
    output logic        ex_MemRead,
    output logic        ex_MemWrite,
    output logic [1:0]  ex_WbSel,
    output logic        ex_Branch,
    output logic        ex_Jal,
    output logic        ex_Jalr,
    output logic        ex_Halt
);
    // =====================================================
    // Les fils internes de l'étage
    // =====================================================
    // sorties de decode
    logic [6:0]  opcode;
    logic [4:0]  rd, rs1, rs2;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [31:0] imm;

    // sorties du regfile
    logic [31:0] rd1, rd2;

    // sorties de control
    logic        RegWrite, AluSrcB, MemRead, MemWrite, Branch, Jal, Jalr, Halt;
    logic [1:0]  AluSrcA, WbSel;
    logic [3:0]  AluCtrl;
    // =====================================================
    // 1. Decode : découper l'instruction + constante
    // =====================================================
    decode u_decode (
        .instr  (id_instr),
        .opcode (opcode),
        .rd     (rd),
        .funct3 (funct3),
        .rs1    (rs1),
        .rs2    (rs2),
        .funct7 (funct7),
        .imm    (imm)
    );

    // =====================================================
    // 2. Regfile : lire rs1 et rs2 (et écrire depuis WB)
    // =====================================================
    Regfile u_regfile (
        .clk (clk),
        .rs1 (rs1),
        .rs2 (rs2),
        .rd1 (rd1),
        .rd2 (rd2),
        .we  (wb_RegWrite),
        .wa  (wb_rd),
        .wd  (wb_data)
    );

    // =====================================================
    // 3. Control : produire les signaux de contrôle
    // =====================================================
    control u_control (
        .opcode   (opcode),
        .funct3   (funct3),
        .funct7   (funct7),
        .RegWrite (RegWrite),
        .AluSrcA  (AluSrcA),
        .AluSrcB  (AluSrcB),
        .AluCtrl  (AluCtrl),
        .MemRead  (MemRead),
        .MemWrite (MemWrite),
        .WbSel    (WbSel),
        .Branch   (Branch),
        .Jal      (Jal),
        .Jalr     (Jalr),
        .Halt     (Halt)
    );
       // =====================================================
    // 4. Hazard unit : faut-il attendre ?
    // =====================================================
    Hazard_unit u_hazard (
        .id_rs1     (rs1),
        .id_rs2     (rs2),
        .ex_MemRead (ex_MemRead),   // sortie de ID/EX (instruction en EX)
        .ex_rd      (ex_rd),        // sortie de ID/EX (instruction en EX)
        .stall      (stall)
    );
// =====================================================
    // 5. Registre ID/EX : ranger le tout pour l'étage EX
    // =====================================================
    ID_EX_REG u_id_ex (
        .clk   (clk),
        .rst   (rst),
        .stall (stall),
        .flush (flush),

        // données
        .id_pc       (id_pc),
        .id_pc_plus4 (id_pc_plus4),
        .id_rd1      (rd1),
        .id_rd2      (rd2),
        .id_imm      (imm),
        .id_rd       (rd),
        .id_rs1      (rs1),
        .id_rs2      (rs2),
        .id_funct3   (funct3),

        // contrôle
        .id_RegWrite (RegWrite),
        .id_AluSrcA  (AluSrcA),
        .id_AluSrcB  (AluSrcB),
        .id_AluCtrl  (AluCtrl),
        .id_MemRead  (MemRead),
        .id_MemWrite (MemWrite),
        .id_WbSel    (WbSel),
        .id_Branch   (Branch),
        .id_Jal      (Jal),
        .id_Jalr     (Jalr),
        .id_Halt     (Halt),

        // sorties vers EX
        .ex_pc       (ex_pc),
        .ex_pc_plus4 (ex_pc_plus4),
        .ex_rd1      (ex_rd1),
        .ex_rd2      (ex_rd2),
        .ex_imm      (ex_imm),
        .ex_rd       (ex_rd),
        .ex_rs1      (ex_rs1),
        .ex_rs2      (ex_rs2),
        .ex_funct3   (ex_funct3),
        .ex_RegWrite (ex_RegWrite),
        .ex_AluSrcA  (ex_AluSrcA),
        .ex_AluSrcB  (ex_AluSrcB),
        .ex_AluCtrl  (ex_AluCtrl),
        .ex_MemRead  (ex_MemRead),
        .ex_MemWrite (ex_MemWrite),
        .ex_WbSel    (ex_WbSel),
        .ex_Branch   (ex_Branch),
        .ex_Jal      (ex_Jal),
        .ex_Jalr     (ex_Jalr),
        .ex_Halt     (ex_Halt)
    );

endmodule
