`timescale 1ns / 1ps

module core_wrapper(
    input  logic        clk,
    input  logic        rst,
    input  logic [7:0]  dbg_result_idx,
    output logic [31:0] dbg_result_word,
    output logic [31:0] dbg_pc,
    output logic        dbg_done_seen,
    output logic        dbg_commit_valid,
    output logic [4:0]  dbg_commit_rd,
    output logic [31:0] dbg_commit_wdata
);

    Top_RV32I u_top (
        .clk(clk),
        .rst(rst)
    );

    always_comb begin
        dbg_result_word = {
            u_top.U_RAM.ram_3[dbg_result_idx],
            u_top.U_RAM.ram_2[dbg_result_idx],
            u_top.U_RAM.ram_1[dbg_result_idx],
            u_top.U_RAM.ram_0[dbg_result_idx]
        };
    end

    localparam logic [31:0] DONE_ADDR = 32'h8000207c;

    assign dbg_pc = u_top.w_instr_addr;
    assign dbg_done_seen = u_top.w_mem_data_we
        && (u_top.w_alu_data == DONE_ADDR)
        && (u_top.w_funct3 == 3'b010)
        && (u_top.w_rd2 == 32'hDEADBEEF);

    assign dbg_commit_valid = u_top.U_TOP_CPU.U_DP.i_rf_we;
    assign dbg_commit_rd    = u_top.U_TOP_CPU.U_DP.i_wa;
    assign dbg_commit_wdata = u_top.U_TOP_CPU.U_DP.w_write_back;

endmodule
