`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/05/2026 07:14:43 AM
// Design Name: 
// Module Name: IF_stage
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


module IF_stage(
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,      // de la Hazard unit
    input  logic        flush,      // de EX (saut pris)
    input  logic        taken,      // de EX : 1 = on saute
    input  logic [31:0] target,     // de EX : adresse du saut

    output logic [31:0] id_pc,
    output logic [31:0] id_pc_plus4,
    output logic [31:0] id_instr
    );
        // ---- les fils internes de l'étage ----
    logic [31:0] next_pc;
    logic [31:0] pc;
    logic [31:0] pc_plus4;
    logic [31:0] instr;
    
    mux2 #(.WIDTH(32)) u_npc_mux (
        .in0 (pc_plus4),
        .in1 (target),
        .sel (taken),
        .out (next_pc)
    );
    pc_reg u_pc (
        .clk     (clk),
        .rst     (rst),
        .en      (!stall),          // stall = 1 → le PC ne bouge pas
        .next_pc (next_pc),
        .pc_s      (pc)               // si ton port s'appelle pc_s : .pc_s(pc)
    );
    ader #(.WIDTH(32)) u_pc_plus4 (
    .a   (pc),
    .b   (32'd4),
    .sum (pc_plus4)
     );
     IMEM #(
        .DEPTH     (1024),
        .INIT_FILE ("program.mem")
    ) u_imem (
        .addr  (pc),
        .instr (instr)
    );
    IF_ID_REG u_if_id (
        .clk         (clk),
        .rst         (rst),
        .stall       (stall),
        .flush       (flush),
        .if_pc       (pc),
        .if_pc_plus4 (pc_plus4),
        .if_instr    (instr),
        .id_pc       (id_pc),
        .id_pc_plus4 (id_pc_plus4),
        .id_instr    (id_instr)
    );
    


endmodule
