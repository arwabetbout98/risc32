`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/06/2026 07:12:51 PM
// Design Name: 
// Module Name: controle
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


module control (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,

    output logic       RegWrite,   // écrire le résultat dans rd
    output logic [1:0] AluSrcA,    // entrée A de l'ALU : 00 = rs1, 01 = PC, 10 = 0
    output logic       AluSrcB,    // entrée B de l'ALU : 0 = rs2, 1 = imm
    output logic [3:0] AluCtrl,    // opération de l'ALU
    output logic       MemRead,    // instruction load
    output logic       MemWrite,   // instruction store
    output logic [1:0] WbSel,      // valeur écrite : 00 = ALU, 01 = mémoire, 10 = PC+4
    output logic       Branch,     // branchement conditionnel
    output logic       Jal,        // instruction jal
    output logic       Jalr,       // instruction jalr
    output logic       Halt        // ecall / ebreak : arrêt
);
   // =========================================================
    // Partie 1 : les constantes
    // =========================================================

    // ---- les opcodes (imposés par RISC-V) ----
    localparam logic [6:0] OP_R      = 7'b0110011;   // add, sub, and, or…
    localparam logic [6:0] OP_IMM    = 7'b0010011;   // addi, andi, slli…
    localparam logic [6:0] OP_LOAD   = 7'b0000011;   // lb, lh, lw, lbu, lhu
    localparam logic [6:0] OP_STORE  = 7'b0100011;   // sb, sh, sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011;   // beq, bne, blt…
    localparam logic [6:0] OP_JAL    = 7'b1101111;   // jal
    localparam logic [6:0] OP_JALR   = 7'b1100111;   // jalr
    localparam logic [6:0] OP_LUI    = 7'b0110111;   // lui
    localparam logic [6:0] OP_AUIPC  = 7'b0010111;   // auipc
    localparam logic [6:0] OP_FENCE  = 7'b0001111;   // fence (nop)
    localparam logic [6:0] OP_SYSTEM = 7'b1110011;   // ecall, ebreak

    // ---- les codes de l'ALU (notre choix, voir spec §6) ----
    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SUB  = 4'b0001;
    localparam logic [3:0] ALU_AND  = 4'b0010;
    localparam logic [3:0] ALU_OR   = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SLL  = 4'b0101;
    localparam logic [3:0] ALU_SRL  = 4'b0110;
    localparam logic [3:0] ALU_SRA  = 4'b0111;
    localparam logic [3:0] ALU_SLT  = 4'b1000;
    localparam logic [3:0] ALU_SLTU = 4'b1001;

    // =========================================================
    // Partie 2 : l'opération de l'ALU pour les types R et I
    // =========================================================
    logic [3:0] alu_op;

    always_comb begin
        case (funct3)
            3'b000:  alu_op = (opcode == OP_R && funct7[5]) ? ALU_SUB : ALU_ADD;  // add / sub / addi
            3'b001:  alu_op = ALU_SLL;                                           // sll / slli
            3'b010:  alu_op = ALU_SLT;                                           // slt / slti
            3'b011:  alu_op = ALU_SLTU;                                          // sltu / sltiu
            3'b100:  alu_op = ALU_XOR;                                           // xor / xori
            3'b101:  alu_op = funct7[5] ? ALU_SRA : ALU_SRL;                     // srl, sra / srli, srai
            3'b110:  alu_op = ALU_OR;                                            // or / ori
            3'b111:  alu_op = ALU_AND;                                           // and / andi
            default: alu_op = ALU_ADD;
        endcase
    end

    // =========================================================
    // Partie 3 : les signaux de contrôle selon la famille
    // =========================================================
    always_comb begin
        // ---- valeurs par défaut : l'instruction ne fait rien ----
        RegWrite = 1'b0;
        AluSrcA  = 2'b00;
        AluSrcB  = 1'b0;
        AluCtrl  = ALU_ADD;
        MemRead  = 1'b0;
        MemWrite = 1'b0;
        WbSel    = 2'b00;
        Branch   = 1'b0;
        Jal      = 1'b0;
        Jalr     = 1'b0;
        Halt     = 1'b0;

        case (opcode)
            // add, sub, and… : rd = rs1 op rs2
            OP_R: begin
                RegWrite = 1'b1;
                AluCtrl  = alu_op;
            end

            // addi, andi… : rd = rs1 op imm
            OP_IMM: begin
                RegWrite = 1'b1;
                AluSrcB  = 1'b1;
                AluCtrl  = alu_op;
            end

            // lw, lb… : rd = mémoire[rs1 + imm]
            OP_LOAD: begin
                RegWrite = 1'b1;
                AluSrcB  = 1'b1;
                MemRead  = 1'b1;
                WbSel    = 2'b01;
            end

            // sw, sb… : mémoire[rs1 + imm] = rs2
            OP_STORE: begin
                AluSrcB  = 1'b1;
                MemWrite = 1'b1;
            end

            // beq, bne… : si condition, PC = PC + imm
            OP_BRANCH: begin
                AluSrcA  = 2'b01;
                AluSrcB  = 1'b1;
                Branch   = 1'b1;
            end

            // jal : rd = PC + 4 ; PC = PC + imm
            OP_JAL: begin
                RegWrite = 1'b1;
                AluSrcA  = 2'b01;
                AluSrcB  = 1'b1;
                WbSel    = 2'b10;
                Jal      = 1'b1;
            end

            // jalr : rd = PC + 4 ; PC = (rs1 + imm) & ~1
            OP_JALR: begin
                RegWrite = 1'b1;
                AluSrcB  = 1'b1;
                WbSel    = 2'b10;
                Jalr     = 1'b1;
            end

            // lui : rd = imm (0 + imm)
            OP_LUI: begin
                RegWrite = 1'b1;
                AluSrcA  = 2'b10;
                AluSrcB  = 1'b1;
            end

            // auipc : rd = PC + imm
            OP_AUIPC: begin
                RegWrite = 1'b1;
                AluSrcA  = 2'b01;
                AluSrcB  = 1'b1;
            end

            // ecall, ebreak : arrêt
            OP_SYSTEM: begin
                Halt     = 1'b1;
            end

            // fence et opcodes inconnus : nop (tout reste à 0)
            default: ;
        endcase
    end

endmodule
