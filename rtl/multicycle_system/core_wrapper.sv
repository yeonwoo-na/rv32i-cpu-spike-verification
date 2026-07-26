`timescale 1ns / 1ps

module core_wrapper_system(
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
    output logic [63:0] dbg_instr_count,
    output logic        dbg_mem_valid,
    output logic        dbg_mem_ready,
    output logic        dbg_mem_error,
    output logic        dbg_apb_req_valid,
    output logic        dbg_apb_rsp_valid,
    output logic        dbg_apb_rsp_error
);

    wire [15:0] dummy_gpo;
    tri  [3:0]  dummy_gpio;

    Top_module u_top (
        .clk       (clk),
        .rst       (rst),
        .i_uart_rx (1'b1),
        .o_uart_tx (),
        .i_gpi_sw  ({3'b000, dbg_result_idx}),
        .io_gpo    (dummy_gpo),
        .io_gpio   (dummy_gpio),
        .i_baud_sel(4'b0000)
    );

    assign dbg_result_word   = u_top.w_dbg_result_word;
    assign dbg_pc            = u_top.w_pc_data;
    assign dbg_done_seen     = (u_top.w_dbg_result_word == 32'hDEAD_BEEF);
    assign dbg_instr_done    = u_top.w_instr_done;
    assign dbg_state         = u_top.w_state_dbg;
    assign dbg_commit_valid  = u_top.w_commit_valid;
    assign dbg_commit_rd     = u_top.w_commit_rd;
    assign dbg_commit_wdata  = u_top.w_commit_wdata;
    assign dbg_cycle_count   = u_top.w_cycle_count_q;
    assign dbg_instr_count   = u_top.w_instr_count_q;
    assign dbg_mem_valid     = u_top.w_cpu_mem_valid;
    assign dbg_mem_ready     = u_top.w_cpu_mem_ready;
    assign dbg_mem_error     = u_top.w_cpu_mem_error;
    assign dbg_apb_req_valid = u_top.w_apb_req_valid;
    assign dbg_apb_rsp_valid = u_top.w_apb_rsp_valid;
    assign dbg_apb_rsp_error = u_top.w_apb_rsp_error;

endmodule
