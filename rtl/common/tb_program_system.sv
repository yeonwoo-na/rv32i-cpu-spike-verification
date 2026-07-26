`timescale 1ns / 1ps

module tb_program_system;
    logic clk;
    logic rst;
    integer cycle;
    integer i;
    integer timeout_cycles;
    integer result_words;
    integer f_hw;
    integer f_trace;
    integer f_commit;
    integer f_state;
    integer f_perf;
    string hw_results_path;
    string instr_trace_path;
    string rtl_commit_path;
    string state_trace_path;
    string perf_summary_path;

    logic [7:0]  dbg_result_idx;
    logic [31:0] dbg_result_word;
    logic [31:0] dbg_pc;
    logic        dbg_done_seen;
    logic        dbg_instr_done;
    logic [3:0]  dbg_state;
    logic        dbg_commit_valid;
    logic [4:0]  dbg_commit_rd;
    logic [31:0] dbg_commit_wdata;
    logic [63:0] dbg_cycle_count;
    logic [63:0] dbg_instr_count;
    logic        dbg_mem_valid;
    logic        dbg_mem_ready;
    logic        dbg_mem_error;
    logic        dbg_apb_req_valid;
    logic        dbg_apb_rsp_valid;
    logic        dbg_apb_rsp_error;

    integer state_counts [0:15];
    integer mem_wait_cycles;
    integer apb_wait_cycles;
    integer mem_valid_cycles;
    integer apb_req_cycles;
    integer mem_error_cycles;
    integer apb_error_cycles;
    integer commit_cycles;
    integer instr_done_cycles;

    localparam [31:0] RESULT_BASE = 32'h1000_0000;
    localparam [31:0] DONE_FLAG   = 32'hDEAD_BEEF;

    core_wrapper_system dut (
        .clk            (clk),
        .rst            (rst),
        .dbg_result_idx (dbg_result_idx),
        .dbg_result_word(dbg_result_word),
        .dbg_pc         (dbg_pc),
        .dbg_done_seen  (dbg_done_seen),
        .dbg_instr_done (dbg_instr_done),
        .dbg_state      (dbg_state),
        .dbg_commit_valid(dbg_commit_valid),
        .dbg_commit_rd  (dbg_commit_rd),
        .dbg_commit_wdata(dbg_commit_wdata),
        .dbg_cycle_count(dbg_cycle_count),
        .dbg_instr_count(dbg_instr_count),
        .dbg_mem_valid  (dbg_mem_valid),
        .dbg_mem_ready  (dbg_mem_ready),
        .dbg_mem_error  (dbg_mem_error),
        .dbg_apb_req_valid(dbg_apb_req_valid),
        .dbg_apb_rsp_valid(dbg_apb_rsp_valid),
        .dbg_apb_rsp_error(dbg_apb_rsp_error)
    );

    function automatic string state_name(input logic [3:0] state);
        case (state)
            4'd0:  state_name = "FETCH";
            4'd1:  state_name = "DECODE";
            4'd2:  state_name = "MEM_ADDR";
            4'd3:  state_name = "MEM_READ";
            4'd4:  state_name = "MEM_WB";
            4'd5:  state_name = "MEM_WRITE";
            4'd6:  state_name = "EXEC_R";
            4'd7:  state_name = "WB_ALU";
            4'd8:  state_name = "BRANCH";
            4'd9:  state_name = "EXEC_I";
            4'd10: state_name = "JAL";
            4'd11: state_name = "JALR";
            4'd12: state_name = "LUI";
            4'd13: state_name = "AUIPC";
            4'd14: state_name = "FAULT";
            default: state_name = "UNKNOWN";
        endcase
    endfunction

    task automatic dump_results;
        reg [31:0] v;
        begin
            f_hw = $fopen(hw_results_path, "w");
            $fdisplay(f_hw, "address,value");
            for (i = 0; i < result_words; i = i + 1) begin
                dbg_result_idx = i[7:0];
                @(posedge clk);
                #1;
                v = dbg_result_word;
                $fdisplay(f_hw, "0x%08h,0x%08h", RESULT_BASE + i*4, v);
            end
            $fclose(f_hw);
        end
    endtask

    task automatic write_perf_summary(input string status_name);
        real cpi_value;
        real ipc_value;
        begin
            cpi_value = (dbg_instr_count != 0) ? (1.0 * dbg_cycle_count) / dbg_instr_count : 0.0;
            ipc_value = (dbg_cycle_count != 0) ? (1.0 * dbg_instr_count) / dbg_cycle_count : 0.0;
            f_perf = $fopen(perf_summary_path, "w");
            $fdisplay(f_perf, "status,sim_cycles,dut_cycle_count,dut_instr_count,cpi,ipc,commit_cycles,instr_done_cycles,mem_valid_cycles,mem_wait_cycles,apb_req_cycles,apb_wait_cycles,mem_error_cycles,apb_error_cycles,fetch_cycles,decode_cycles,mem_addr_cycles,mem_read_cycles,mem_wb_cycles,mem_write_cycles,exec_r_cycles,wb_alu_cycles,branch_cycles,exec_i_cycles,jal_cycles,jalr_cycles,lui_cycles,auipc_cycles,fault_cycles");
            $fdisplay(
                f_perf,
                "%s,%0d,%0d,%0d,%.6f,%.6f,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                status_name, cycle, dbg_cycle_count, dbg_instr_count, cpi_value, ipc_value,
                commit_cycles, instr_done_cycles, mem_valid_cycles, mem_wait_cycles,
                apb_req_cycles, apb_wait_cycles, mem_error_cycles, apb_error_cycles,
                state_counts[0], state_counts[1], state_counts[2], state_counts[3],
                state_counts[4], state_counts[5], state_counts[6], state_counts[7],
                state_counts[8], state_counts[9], state_counts[10], state_counts[11],
                state_counts[12], state_counts[13], state_counts[14]
            );
            $fclose(f_perf);
        end
    endtask

    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycle = 0;
        dbg_result_idx = '0;
        mem_wait_cycles = 0;
        apb_wait_cycles = 0;
        mem_valid_cycles = 0;
        apb_req_cycles = 0;
        mem_error_cycles = 0;
        apb_error_cycles = 0;
        commit_cycles = 0;
        instr_done_cycles = 0;

        for (i = 0; i < 16; i = i + 1) begin
            state_counts[i] = 0;
        end

        if (!$value$plusargs("TIMEOUT_CYCLES=%d", timeout_cycles)) timeout_cycles = 20000000;
        if (!$value$plusargs("RESULT_WORDS=%d", result_words)) result_words = 16;
        if (!$value$plusargs("HW_RESULTS=%s", hw_results_path)) hw_results_path = "hw_results.csv";
        if (!$value$plusargs("INSTR_TRACE=%s", instr_trace_path)) instr_trace_path = "instr_trace.csv";
        if (!$value$plusargs("RTL_COMMIT=%s", rtl_commit_path)) rtl_commit_path = "rtl_commit.log";
        if (!$value$plusargs("STATE_TRACE=%s", state_trace_path)) state_trace_path = "state_trace.csv";
        if (!$value$plusargs("PERF_SUMMARY=%s", perf_summary_path)) perf_summary_path = "perf_summary.csv";

        repeat (10) @(posedge clk);
        rst = 1'b0;
        dbg_result_idx = result_words - 1;

        f_trace = $fopen(instr_trace_path, "w");
        f_commit = $fopen(rtl_commit_path, "w");
        f_state = $fopen(state_trace_path, "w");
        $fdisplay(f_trace, "Time(ns),PC");
        $fdisplay(f_commit, "# RTL commit log: PC rd value");
        $fdisplay(f_state, "cycle,time_ns,pc,state,state_name,mem_valid,mem_ready,mem_error,apb_req_valid,apb_rsp_valid,apb_rsp_error,commit_valid,instr_done,dut_cycle_count,dut_instr_count");

        while (cycle < timeout_cycles) begin
            @(posedge clk);
            cycle = cycle + 1;
            #1;

            state_counts[dbg_state] = state_counts[dbg_state] + 1;
            if (dbg_mem_valid) mem_valid_cycles = mem_valid_cycles + 1;
            if (dbg_mem_valid && !dbg_mem_ready) mem_wait_cycles = mem_wait_cycles + 1;
            if (dbg_apb_req_valid) apb_req_cycles = apb_req_cycles + 1;
            if (dbg_apb_req_valid && !dbg_apb_rsp_valid) apb_wait_cycles = apb_wait_cycles + 1;
            if (dbg_mem_error) mem_error_cycles = mem_error_cycles + 1;
            if (dbg_apb_rsp_error) apb_error_cycles = apb_error_cycles + 1;
            if (dbg_commit_valid && (dbg_commit_rd != 5'd0)) commit_cycles = commit_cycles + 1;
            if (dbg_instr_done) instr_done_cycles = instr_done_cycles + 1;

            $fdisplay(
                f_state,
                "%0d,%0t,%h,%0d,%s,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                cycle, $time, dbg_pc, dbg_state, state_name(dbg_state),
                dbg_mem_valid, dbg_mem_ready, dbg_mem_error,
                dbg_apb_req_valid, dbg_apb_rsp_valid, dbg_apb_rsp_error,
                dbg_commit_valid, dbg_instr_done, dbg_cycle_count, dbg_instr_count
            );

            if (dbg_done_seen || (dbg_result_word == DONE_FLAG)) begin
                $display("DONE at cycle = %0d", cycle);
                $fclose(f_trace);
                $fclose(f_commit);
                $fclose(f_state);
                dump_results();
                write_perf_summary("done");
                $finish;
            end
        end

        $display("TIMEOUT at cycle = %0d", cycle);
        $display("last pc = 0x%08h", dbg_pc);
        $fclose(f_trace);
        $fclose(f_commit);
        $fclose(f_state);
        dump_results();
        write_perf_summary("timeout");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst && (f_trace != 0)) begin
            $fdisplay(f_trace, "%0t,%h", $time, dbg_pc);
        end
    end

    always @(posedge clk) begin
        if (!rst && (f_commit != 0) && dbg_commit_valid && (dbg_commit_rd != 5'd0)) begin
            $fdisplay(f_commit, "%h x%0d 0x%08h", dbg_pc, dbg_commit_rd, dbg_commit_wdata);
        end
    end

endmodule
