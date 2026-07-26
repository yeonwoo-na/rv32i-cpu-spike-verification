`timescale 1ns / 1ps

module multicycle_verify_top (
    input  logic        clk,
    input  logic        rst,
    input  logic [ 7:0] i_dbg_result_idx,
    output logic [31:0] o_pc_data,
    output logic [31:0] o_dbg_result_word,
    output logic        o_done_store,
    output logic        o_instr_done,
    output logic [ 3:0] o_state_dbg,
    output logic        o_commit_valid,
    output logic [ 4:0] o_commit_rd,
    output logic [31:0] o_commit_wdata,
    output logic [63:0] o_cycle_count,
    output logic [63:0] o_instr_count
);

    logic        w_cpu_mem_valid;
    logic        w_cpu_mem_write;
    logic [31:0] w_cpu_mem_addr;
    logic [31:0] w_cpu_mem_wdata;
    logic [ 2:0] w_cpu_mem_funct3;
    logic        w_cpu_mem_ready;
    logic [31:0] w_cpu_mem_rdata;
    logic        w_cpu_mem_error;

    logic        w_mem_req_valid;
    logic        w_mem_req_write;
    logic [31:0] w_mem_req_addr;
    logic [31:0] w_mem_req_wdata;
    logic [ 2:0] w_mem_req_funct3;
    logic        w_mem_rsp_valid;
    logic [31:0] w_mem_rsp_rdata;
    logic        w_mem_rsp_error;

    logic [63:0] w_cycle_count_q;
    logic [63:0] w_instr_count_q;

    localparam logic [31:0] RESULT_BASE_ADDR = 32'h1000_0000;
    localparam logic [31:0] DONE_FLAG        = 32'hDEAD_BEEF;

    Top_CPU U_TOP_CPU (
        .clk           (clk),
        .rst           (rst),
        .i_mem_ready   (w_cpu_mem_ready),
        .i_mem_rdata   (w_cpu_mem_rdata),
        .i_mem_error   (w_cpu_mem_error),
        .o_mem_valid   (w_cpu_mem_valid),
        .o_mem_write   (w_cpu_mem_write),
        .o_mem_addr    (w_cpu_mem_addr),
        .o_mem_wdata   (w_cpu_mem_wdata),
        .o_mem_funct3  (w_cpu_mem_funct3),
        .o_pc_data     (o_pc_data),
        .o_instr_done  (o_instr_done),
        .o_state_dbg   (o_state_dbg),
        .o_commit_valid(o_commit_valid),
        .o_commit_rd   (o_commit_rd),
        .o_commit_wdata(o_commit_wdata)
    );

    Top_Memory_CNTL U_MEM_CTRL (
        .clk            (clk),
        .rst            (rst),
        .i_req_valid    (w_cpu_mem_valid),
        .i_req_write    (w_cpu_mem_write),
        .i_req_addr     (w_cpu_mem_addr),
        .i_req_wdata    (w_cpu_mem_wdata),
        .i_req_funct3   (w_cpu_mem_funct3),
        .o_rsp_valid    (w_cpu_mem_ready),
        .o_rsp_rdata    (w_cpu_mem_rdata),
        .o_rsp_error    (w_cpu_mem_error),
        .o_mem_req_valid(w_mem_req_valid),
        .o_mem_req_write(w_mem_req_write),
        .o_mem_req_addr (w_mem_req_addr),
        .o_mem_req_wdata(w_mem_req_wdata),
        .o_mem_req_funct3(w_mem_req_funct3),
        .i_mem_rsp_valid(w_mem_rsp_valid),
        .i_mem_rsp_rdata(w_mem_rsp_rdata),
        .i_mem_rsp_error(w_mem_rsp_error),
        .o_apb_req_valid(),
        .o_apb_req_write(),
        .o_apb_req_addr (),
        .o_apb_req_wdata(),
        .o_apb_req_funct3(),
        .i_apb_rsp_valid(1'b0),
        .i_apb_rsp_rdata(32'b0),
        .i_apb_rsp_error(1'b0)
    );

    Top_Memory U_TOP_MEMORY (
        .clk           (clk),
        .rst           (rst),
        .i_req_valid   (w_mem_req_valid),
        .i_req_write   (w_mem_req_write),
        .i_req_addr    (w_mem_req_addr),
        .i_req_wdata   (w_mem_req_wdata),
        .i_req_funct3  (w_mem_req_funct3),
        .i_dbg_result_idx(i_dbg_result_idx),
        .o_rsp_valid   (w_mem_rsp_valid),
        .o_rsp_rdata   (w_mem_rsp_rdata),
        .o_rsp_error   (w_mem_rsp_error),
        .o_dbg_result_word(o_dbg_result_word)
    );

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            w_cycle_count_q <= 64'd0;
            w_instr_count_q <= 64'd0;
        end else begin
            w_cycle_count_q <= w_cycle_count_q + 64'd1;
            if (o_instr_done) begin
                w_instr_count_q <= w_instr_count_q + 64'd1;
            end
        end
    end

    assign o_done_store = w_cpu_mem_valid && w_cpu_mem_ready && w_cpu_mem_write
        && (w_cpu_mem_addr >= RESULT_BASE_ADDR)
        && (w_cpu_mem_wdata == DONE_FLAG);

    assign o_cycle_count = w_cycle_count_q;
    assign o_instr_count = w_instr_count_q;

endmodule
