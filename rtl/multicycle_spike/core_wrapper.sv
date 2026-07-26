`timescale 1ns / 1ps

module core_wrapper_spike(
    input  logic        clk,
    input  logic        rst,
    input  logic [7:0]  dbg_result_idx,
    output logic [31:0] dbg_result_word,
    output logic [31:0] dbg_pc,
    output logic        dbg_done_seen,
    output logic        dbg_instr_done,
    output logic [3:0]  dbg_state,
    output logic        dbg_commit_valid,
    output logic [4:0]  dbg_commit_rd,
    output logic [31:0] dbg_commit_wdata,
    output logic [63:0] dbg_cycle_count,
    output logic [63:0] dbg_instr_count
);

    multicycle_verify_top u_top (
        .clk            (clk),
        .rst            (rst),
        .i_dbg_result_idx(dbg_result_idx),
        .o_pc_data      (dbg_pc),
        .o_dbg_result_word(dbg_result_word),
        .o_done_store   (dbg_done_seen),
        .o_instr_done   (dbg_instr_done),
        .o_state_dbg    (dbg_state),
        .o_commit_valid (dbg_commit_valid),
        .o_commit_rd    (dbg_commit_rd),
        .o_commit_wdata (dbg_commit_wdata),
        .o_cycle_count  (dbg_cycle_count),
        .o_instr_count  (dbg_instr_count)
    );

endmodule
