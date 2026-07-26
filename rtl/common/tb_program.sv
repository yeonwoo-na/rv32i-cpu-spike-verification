`timescale 1ns / 1ps

module tb_program;
    logic clk;
    logic rst;
    integer cycle;
    integer f_hw;
    integer f_trace;
    integer f_commit;
    integer i;
    integer timeout_cycles;
    integer result_words;
    reg [31:0] result_base;
    string  hw_results_path;
    string  instr_trace_path;
    string  rtl_commit_path;

    logic [7:0]  dbg_result_idx;
    logic [31:0] dbg_result_word;
    logic [31:0] dbg_pc;
    logic        dbg_done_seen;
    logic        dbg_commit_valid;
    logic [4:0]  dbg_commit_rd;
    logic [31:0] dbg_commit_wdata;

    localparam [31:0] DEFAULT_RESULT_BASE = 32'h8000_2000;
    localparam [31:0] DONE_FLAG   = 32'hDEAD_BEEF;

    core_wrapper dut (
        .clk(clk),
        .rst(rst),
        .dbg_result_idx(dbg_result_idx),
        .dbg_result_word(dbg_result_word),
        .dbg_pc(dbg_pc),
        .dbg_done_seen(dbg_done_seen),
        .dbg_commit_valid(dbg_commit_valid),
        .dbg_commit_rd(dbg_commit_rd),
        .dbg_commit_wdata(dbg_commit_wdata)
    );

    always #5 clk = ~clk;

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
                $fdisplay(f_hw, "0x%08h,0x%08h", result_base + i*4, v);
            end
            $fclose(f_hw);
            $display("[tb_program] results saved to %s", hw_results_path);
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycle = 0;
        dbg_result_idx = '0;

        if (!$value$plusargs("TIMEOUT_CYCLES=%d", timeout_cycles)) timeout_cycles = 20000000;
        if (!$value$plusargs("RESULT_WORDS=%d",  result_words))   result_words   = 16;
        if (!$value$plusargs("RESULT_BASE=%h",   result_base))    result_base    = DEFAULT_RESULT_BASE;
        if (!$value$plusargs("HW_RESULTS=%s",    hw_results_path)) hw_results_path = "hw_results.csv";
        if (!$value$plusargs("INSTR_TRACE=%s",   instr_trace_path)) instr_trace_path = "instr_trace.csv";
        if (!$value$plusargs("RTL_COMMIT=%s",    rtl_commit_path))  rtl_commit_path  = "rtl_commit.log";

        repeat(10) @(posedge clk);
        rst = 1'b0;
        dbg_result_idx = result_words - 1;

        f_trace  = $fopen(instr_trace_path, "w");
        f_commit = $fopen(rtl_commit_path, "w");
        $fdisplay(f_trace,  "Time(ns),PC");
        $fdisplay(f_commit, "# RTL commit log ? PC rd value");

        while (cycle < timeout_cycles) begin
            @(posedge clk);
            cycle = cycle + 1;
            #1;

            if ((cycle % 1000000) == 0) begin
                $display("progress: cycle=%0d pc=0x%08h done_word=0x%08h",
                         cycle, dbg_pc, dbg_result_word);
            end

            if (dbg_done_seen || (dbg_result_word == DONE_FLAG)) begin
                $display("DONE at cycle = %0d", cycle);
                $fclose(f_trace);
                $fclose(f_commit);
                f_trace = 0;
                f_commit = 0;
                dump_results();
                $finish;
            end
        end

        $display("TIMEOUT at cycle = %0d", cycle);
        $display("last pc = 0x%08h", dbg_pc);
        $fclose(f_trace);
        $fclose(f_commit);
        f_trace = 0;
        f_commit = 0;
        dump_results();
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
