`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/13/2026 08:18:51 AM
// Design Name: 
// Module Name: CPU_TOP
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


module CPU_TOP(
    input  logic        clk,
    input  logic        rst,
    output logic        halt,           // ← virgule ajoutée

    // ---------- sorties de debug (pour la synthese) ----------
    output logic [31:0] dbg_wb_data,    // la valeur ecrite dans un registre
    output logic [4:0]  dbg_wb_rd,      // dans quel registre
    output logic        dbg_wb_we,      // est-ce qu'on ecrit ?
    output logic [31:0] dbg_pc          // l'adresse de l'instruction (pas de virgule : dernier port)
    );

    
    
    // =====================================================
    // Fils IF → ID
    // =====================================================
    logic [31:0] id_pc, id_pc_plus4, id_instr;
    // =====================================================
    // Fils de retour vers IF
    // =====================================================
    logic        stall;          // ID → IF
    logic        taken;          // EX → IF et ID (sert aussi de flush)
    logic [31:0] target;         // EX → IF
        // =====================================================
    // 1. Étage IF
    // =====================================================
    IF_stage u_if (
        .clk         (clk),
        .rst         (rst),
        .stall       (stall),
        .flush       (taken),         // flush = taken
        .taken       (taken),
        .target      (target),
        .id_pc       (id_pc),
        .id_pc_plus4 (id_pc_plus4),
        .id_instr    (id_instr)
    );
        // =====================================================
    // Fils ID → EX (sorties de ID/EX)
    // =====================================================
    logic [31:0] ex_pc, ex_pc_plus4, ex_rd1, ex_rd2, ex_imm;
    logic [4:0]  ex_rd, ex_rs1, ex_rs2;
    logic [2:0]  ex_funct3;
    logic        ex_RegWrite, ex_AluSrcB, ex_MemRead, ex_MemWrite;
    logic [1:0]  ex_AluSrcA, ex_WbSel;
    logic [3:0]  ex_AluCtrl;
    logic        ex_Branch, ex_Jal, ex_Jalr, ex_Halt;
    
        // =====================================================
    // Fils de retour WB → ID et EX
    // =====================================================
    logic [31:0] wb_data;
    logic [4:0]  wb_rd;
    logic        wb_RegWrite;
    
        // =====================================================
    // 2. Étage ID
    // =====================================================
    ID_Stage u_id (
        .clk         (clk),
        .rst         (rst),
        .flush       (taken),         // flush = taken

        .id_pc       (id_pc),
        .id_pc_plus4 (id_pc_plus4),
        .id_instr    (id_instr),

        .wb_RegWrite (wb_RegWrite),   // retour depuis WB
        .wb_rd       (wb_rd),
        .wb_data     (wb_data),

        .stall       (stall),         // retour vers IF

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
    
        // =====================================================
    // Fils EX → MEM (sorties de EX/MEM)
    // =====================================================
    logic [31:0] mem_alu_result, mem_rs2_data, mem_pc_plus4;
    logic [4:0]  mem_rd;
    logic [2:0]  mem_funct3;
    logic        mem_RegWrite, mem_MemRead, mem_MemWrite, mem_Halt;
    logic [1:0]  mem_WbSel;
    
    // =====================================================
    // Fil de retour MEM → EX (forwarding)
    // =====================================================
    logic [31:0] mem_fwd_data;
    
    // =====================================================
    // 3. Étage EX
    // =====================================================
    EX_stage u_ex (
        .clk            (clk),
        .rst            (rst),

        .ex_pc          (ex_pc),
        .ex_pc_plus4    (ex_pc_plus4),
        .ex_rd1         (ex_rd1),
        .ex_rd2         (ex_rd2),
        .ex_imm         (ex_imm),
        .ex_rd          (ex_rd),
        .ex_rs1         (ex_rs1),
        .ex_rs2         (ex_rs2),
        .ex_funct3      (ex_funct3),
        .ex_RegWrite    (ex_RegWrite),
        .ex_AluSrcA     (ex_AluSrcA),
        .ex_AluSrcB     (ex_AluSrcB),
        .ex_AluCtrl     (ex_AluCtrl),
        .ex_MemRead     (ex_MemRead),
        .ex_MemWrite    (ex_MemWrite),
        .ex_WbSel       (ex_WbSel),
        .ex_Branch      (ex_Branch),
        .ex_Jal         (ex_Jal),
        .ex_Jalr        (ex_Jalr),
        .ex_Halt        (ex_Halt),

        .wb_rd          (wb_rd),          // retour depuis WB (forwarding)
        .wb_RegWrite    (wb_RegWrite),
        .wb_data        (wb_data),
        .mem_fwd_data   (mem_fwd_data),   // retour depuis MEM (forwarding)

        .taken          (taken),          // vers IF et ID
        .target         (target),         // vers IF

        .mem_alu_result (mem_alu_result),
        .mem_rs2_data   (mem_rs2_data),
        .mem_pc_plus4   (mem_pc_plus4),
        .mem_rd         (mem_rd),
        .mem_funct3     (mem_funct3),
        .mem_RegWrite   (mem_RegWrite),
        .mem_MemRead    (mem_MemRead),    // non utilisé après EX
        .mem_MemWrite   (mem_MemWrite),
        .mem_WbSel      (mem_WbSel),
        .mem_Halt       (mem_Halt)
    );
    // =====================================================
    // Fils MEM → WB (sorties de MEM/WB)
    // =====================================================
    logic [31:0] wb_alu_result, wb_load_data, wb_pc_plus4;
    logic [4:0]  wb_rd_q;        // wb_rd tel qu'il sort de MEM/WB
    logic        wb_RegWrite_q;  // wb_RegWrite tel qu'il sort de MEM/WB
    logic [1:0]  wb_WbSel;
    logic        wb_Halt;
    
       // =====================================================
    // 4. Étage MEM
    // =====================================================
    MEM_Stage u_mem (
        .clk            (clk),
        .rst            (rst),

        .mem_alu_result (mem_alu_result),
        .mem_rs2_data   (mem_rs2_data),
        .mem_pc_plus4   (mem_pc_plus4),
        .mem_rd         (mem_rd),
        .mem_funct3     (mem_funct3),
        .mem_RegWrite   (mem_RegWrite),
        .mem_MemWrite   (mem_MemWrite),
        .mem_WbSel      (mem_WbSel),
        .mem_Halt       (mem_Halt),

        .mem_fwd_data   (mem_fwd_data),   // retour vers EX

        .wb_alu_result  (wb_alu_result),
        .wb_load_data   (wb_load_data),
        .wb_pc_plus4    (wb_pc_plus4),
        .wb_rd          (wb_rd_q),
        .wb_RegWrite    (wb_RegWrite_q),
        .wb_WbSel       (wb_WbSel),
        .wb_Halt        (wb_Halt)
    );
    // =====================================================
    // 5. Étage WB
    // =====================================================
    WB_Stage u_wb (
        .wb_alu_result  (wb_alu_result),
        .wb_load_data   (wb_load_data),
        .wb_pc_plus4    (wb_pc_plus4),
        .wb_WbSel       (wb_WbSel),
        .wb_Halt        (wb_Halt),
        .wb_rd_in       (wb_rd_q),
        .wb_RegWrite_in (wb_RegWrite_q),

        .wb_data        (wb_data),        // retour vers ID et EX
        .wb_rd          (wb_rd),          // retour vers ID et EX
        .wb_RegWrite    (wb_RegWrite),    // retour vers ID et EX
        .halt           (halt)            // sortie du CPU
    );
     // =====================================================
    // Sorties de debug : on rend visible le travail du CPU
    // =====================================================
    assign dbg_wb_data = wb_data;       // valeur ecrite en WB
    assign dbg_wb_rd   = wb_rd;         // registre ecrit en WB
    assign dbg_wb_we   = wb_RegWrite;   // ecriture active ?
    assign dbg_pc      = id_pc;         // adresse de l'instruction en ID

endmodule
