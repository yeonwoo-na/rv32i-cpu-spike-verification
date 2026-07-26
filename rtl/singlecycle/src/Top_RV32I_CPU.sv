`timescale 1ns / 1ps

module Top_RV32I_CPU (
    input         clk,
    input         rst,
    input  [31:0] i_instr_data,
    input  [31:0] i_mem_r_data,
    output [31:0] o_instr_addr,
    output        o_mem_data_we,
    output [31:0] o_rd2,
    output [31:0] o_alu,
    output [ 2:0] o_funct3
);

    logic w_rf_we;
    logic [3:0] w_alu_control;
    logic w_alusrc;
    logic [2:0] w_write_back; 
    logic w_branch;
    logic [31:0] w_pc_next;
    logic w_jal, w_jalr;

    control U_CONTROL (
        .i_funct7     (i_instr_data[31:25]),
        .i_funct3     (i_instr_data[14:12]),
        .i_opcode     (i_instr_data[6:0]),
        .o_rf_we      (w_rf_we),
        .o_alu_control(w_alu_control),
        .o_alusrc     (w_alusrc),
        .o_mem_data_we(o_mem_data_we),
        .o_funct3     (o_funct3),
        .o_write_back (w_write_back),
        .o_branch(w_branch),
        .o_jal(w_jal),       
        .o_jalr(w_jalr) 
    );

    
    pc_reg U_PC(
    .clk(clk),
    .rst(rst),
    .i_pc_next(w_pc_next),
    .o_pc_data(o_instr_addr)
    );
    

    Top_datapath U_DP (
        .clk          (clk),
        .rst          (rst),
        .i_instr_data (i_instr_data),
        .i_mem_r_data (i_mem_r_data),
        .i_ra1        (i_instr_data[19:15]),
        .i_ra2        (i_instr_data[24:20]),
        .i_wa         (i_instr_data[11:7]),
        .i_rf_we      (w_rf_we),
        .i_alu_control(w_alu_control),
        .i_alusrc     (w_alusrc),
        .i_write_back (w_write_back),
        .i_branch     (w_branch),
        .i_pc_data    (o_instr_addr),
        .o_pc_next    (w_pc_next),
        .o_rd2        (o_rd2),
        .o_alu        (o_alu),
        .i_jal       (w_jal),       
        .i_jalr       (w_jalr) 
    );



endmodule
