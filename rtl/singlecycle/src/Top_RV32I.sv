`timescale 1ns / 1ps

module Top_RV32I (
    input clk,
    input rst
);

    logic [31:0] w_instr_addr, w_instr_data;
    logic w_mem_data_we;
    logic [31:0] w_rd2, w_alu_data;
    logic [ 2:0] w_funct3;
    logic [31:0] w_mem_r_data;

    rom_table U_ROM (
        .i_instr_addr(w_instr_addr),
        .o_instr_data(w_instr_data)
    );

    Top_RV32I_CPU U_TOP_CPU (
        .clk          (clk),
        .rst          (rst),
        .i_instr_data (w_instr_data),
        .i_mem_r_data (w_mem_r_data),
        .o_instr_addr (w_instr_addr),
        .o_mem_data_we(w_mem_data_we),
        .o_rd2        (w_rd2),
        .o_alu        (w_alu_data),
        .o_funct3     (w_funct3)
    );
   

    data_memory U_RAM (
        .clk     (clk),
        .i_addr  (w_alu_data),
        .i_wdata (w_rd2),
        .i_mem_we(w_mem_data_we),
        .i_funct3(w_funct3),
        .o_rdata (w_mem_r_data)
    );
endmodule
