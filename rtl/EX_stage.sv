`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/11/2026 08:31:15 AM
// Design Name: 
// Module Name: EX_stage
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


module EX_stage(

    input  logic        clk,
    input  logic        rst,

    // ---------- depuis ID/EX : données ----------
    input  logic [31:0] ex_pc,
    input  logic [31:0] ex_pc_plus4,
    input  logic [31:0] ex_rd1,
    input  logic [31:0] ex_rd2,
    input  logic [31:0] ex_imm,
    input  logic [4:0]  ex_rd,
    input  logic [4:0]  ex_rs1,
    input  logic [4:0]  ex_rs2,
    input  logic [2:0]  ex_funct3,

    // ---------- depuis ID/EX : contrôle ----------
    input  logic        ex_RegWrite,
    input  logic [1:0]  ex_AluSrcA,
    input  logic        ex_AluSrcB,
    input  logic [3:0]  ex_AluCtrl,
    input  logic        ex_MemRead,
    input  logic        ex_MemWrite,
    input  logic [1:0]  ex_WbSel,
    input  logic        ex_Branch,
    input  logic        ex_Jal,
    input  logic        ex_Jalr,
    input  logic        ex_Halt,

    // ---------- depuis WB : pour le forwarding ----------
    input  logic [4:0]  wb_rd,
    input  logic        wb_RegWrite,
    input  logic [31:0] wb_data,
    // ---------- depuis MEM : pour le forwarding ----------
    input  logic [31:0] mem_fwd_data,

    // ---------- vers IF : le saut ----------
    output logic        taken,           // sert aussi de flush
    output logic [31:0] target,

    // ---------- vers MEM : sorties de EX/MEM ----------
    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_rs2_data,
    output logic [31:0] mem_pc_plus4,
    output logic [4:0]  mem_rd,
    output logic [2:0]  mem_funct3,
    output logic        mem_RegWrite,
    output logic        mem_MemRead,
    output logic        mem_MemWrite,
    output logic [1:0]  mem_WbSel,
    output logic        mem_Halt
    );
        // =====================================================
    // Les fils internes de l'étage
    // =====================================================
    logic [1:0]  ForwardA, ForwardB;     // sorties de la Forwarding unit
    logic [31:0] fwd_rd1, fwd_rd2;       // vraies valeurs de rs1 et rs2
    logic [31:0] alu_a, alu_b;           // entrées de l'ALU
    logic [31:0] alu_result;             // sortie de l'ALU
    logic        cmp;                    // sortie de Compare
    logic [31:0] alu_result_and;         // alu_result avec le bit 0 à 0
    

    // =====================================================
    // 2. Forwarding unit : d'où prendre rs1 et rs2 ?
    // =====================================================
    forwarding_unit u_fwd (
        .ex_rs1       (ex_rs1),
        .ex_rs2       (ex_rs2),
        .mem_rd       (mem_rd),          // sortie de EX/MEM (instruction en MEM)
        .mem_RegWrite (mem_RegWrite),    // sortie de EX/MEM (instruction en MEM)
        .wb_rd        (wb_rd),          //input de Wb numero de registre ela bech yetkteb fil wb  
        .wb_RegWrite  (wb_RegWrite),   //input de wb 
        .ForwardA     (ForwardA),
        .ForwardB     (ForwardB)
    );
        // =====================================================
    // 3. Muxes fwd A et fwd B : les vraies valeurs de rs1 et rs2
    // =====================================================
    mux3 #(.WIDTH(32)) u_fwd_a (
        .in0 (ex_rd1),          // 00 : valeur lue en ID
        .in1 (mem_fwd_data),    // 01 : résultat en MEM
        .in2 (wb_data),         // 10 : résultat en WB
        .sel (ForwardA),
        .out (fwd_rd1)
    );

    mux3 #(.WIDTH(32)) u_fwd_b (
        .in0 (ex_rd2),
        .in1 (mem_fwd_data),
        .in2 (wb_data),
        .sel (ForwardB),
        .out (fwd_rd2)
    );
    
    // =====================================================
    // 4. Muxes AluSrcA et AluSrcB : les entrées de l'ALU
    // =====================================================
    mux3 #(.WIDTH(32)) u_alusrc_a (
        .in0 (fwd_rd1),         // 00 : rs1
        .in1 (ex_pc),           // 01 : PC
        .in2 (32'b0),           // 10 : zéro (lui)
        .sel (ex_AluSrcA),
        .out (alu_a)
    );

    mux2 #(.WIDTH(32)) u_alusrc_b (
        .in0 (fwd_rd2),         // 0 : rs2
        .in1 (ex_imm),          // 1 : constante
        .sel (ex_AluSrcB),
        .out (alu_b)
    );
        // =====================================================
    // 5. ALU : le calcul
    // =====================================================
    ALU u_alu (
        .a        (alu_a),
        .b        (alu_b),
        .alu_ctrl (ex_AluCtrl),
        .result   (alu_result)
    );
    // =====================================================
    // 6. Compare : la condition du branchement est-elle vraie ?
    // =====================================================
    comparateur u_cmp (
        .a      (fwd_rd1),
        .b      (fwd_rd2),
        .funct3 (ex_funct3),
        .cmp    (cmp)
    );

    // =====================================================
    // 7. taken : faut-il sauter ?
    // =====================================================
    Taken_unit u_taken (
        .Branch (ex_Branch),
        .Jal    (ex_Jal),
        .Jalr   (ex_Jalr),
        .cmp    (cmp),
        .taken  (taken)
    );
    
        // =====================================================
    // 8. Cible du saut : "& ~1" + mux Jalr
    // =====================================================
    assign alu_result_and = alu_result & ~32'd1;

    mux2 #(.WIDTH(32)) u_target_mux (
        .in0 (alu_result),      // 0 : beq, jal
        .in1 (alu_result_and),  // 1 : jalr (bit 0 mis à 0)
        .sel (ex_Jalr),
        .out (target)
    );
      // =====================================================
    // 9. Registre EX/MEM : ranger pour l'étage MEM
    // =====================================================
    EX_MEM_REG u_ex_mem (
        .clk            (clk),
        .rst            (rst),

        .ex_alu_result  (alu_result),
        .ex_rs2_data    (fwd_rd2),       // donnée d'un store (après forwarding)
        .ex_pc_plus4    (ex_pc_plus4),
        .ex_rd          (ex_rd),
        .ex_funct3      (ex_funct3),
        .ex_RegWrite    (ex_RegWrite),
        .ex_MemRead     (ex_MemRead),
        .ex_MemWrite    (ex_MemWrite),
        .ex_WbSel       (ex_WbSel),
        .ex_Halt        (ex_Halt),

        .mem_alu_result (mem_alu_result),
        .mem_rs2_data   (mem_rs2_data),
        .mem_pc_plus4   (mem_pc_plus4),
        .mem_rd         (mem_rd),
        .mem_funct3     (mem_funct3),
        .mem_RegWrite   (mem_RegWrite),
        .mem_MemRead    (mem_MemRead),
        .mem_MemWrite   (mem_MemWrite),
        .mem_WbSel      (mem_WbSel),
        .mem_Halt       (mem_Halt)
    );
    
    
    
endmodule
