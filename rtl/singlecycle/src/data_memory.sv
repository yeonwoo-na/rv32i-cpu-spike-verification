`timescale 1ns / 1ps

module data_memory (
    input               clk,
    input        [31:0] i_addr,
    input        [31:0] i_wdata,
    input               i_mem_we,
    input        [ 2:0] i_funct3,
    output logic [31:0] o_rdata
);

    // ----------------------------------------------------
    // 0. 주소 창(window) 설정
    // ----------------------------------------------------
    localparam logic [31:0] DATA_BASE = 32'h8000_2000;
    localparam int RAM_DEPTH = 2048; // 2048 words = 8 KB
    localparam int RAM_BYTES = RAM_DEPTH * 4;

    // ----------------------------------------------------
    // 1. 내부 물리 메모리 선언 (기존 4-Bank 구조 유지)
    // ----------------------------------------------------
    logic [7:0] ram_0 [0:RAM_DEPTH-1];
    logic [7:0] ram_1 [0:RAM_DEPTH-1];
    logic [7:0] ram_2 [0:RAM_DEPTH-1];
    logic [7:0] ram_3 [0:RAM_DEPTH-1];

    wire        w_hit       = (i_addr >= DATA_BASE) && (i_addr < DATA_BASE + RAM_BYTES);
    wire [31:0] w_local     = i_addr - DATA_BASE;
    wire [29:0] w_word_addr = w_local[31:2];
    wire [ 1:0] w_addr_lsb  = w_local[1:0];

    logic [31:0] w_mem_word;
    logic [31:0] w_aligned_data;
    logic [ 3:0] w_byte_we;

    integer k;
    initial begin
        for (k = 0; k < RAM_DEPTH; k = k + 1) begin
            ram_0[k] = 8'h00;
            ram_1[k] = 8'h00;
            ram_2[k] = 8'h00;
            ram_3[k] = 8'h00;
        end
    end

    // ----------------------------------------------------
    // 2. 내부 제어 로직 (기존 방식 유지)
    // ----------------------------------------------------
    always_comb begin
        w_aligned_data = 32'b0;
        w_byte_we      = 4'b0000;

        if (i_mem_we && w_hit) begin
            case (i_funct3)
                3'b000: begin // SB
                    w_aligned_data = {i_wdata[7:0], i_wdata[7:0], i_wdata[7:0], i_wdata[7:0]};
                    case (w_addr_lsb)
                        2'b00: w_byte_we = 4'b0001;
                        2'b01: w_byte_we = 4'b0010;
                        2'b10: w_byte_we = 4'b0100;
                        2'b11: w_byte_we = 4'b1000;
                    endcase
                end
                3'b001: begin // SH
                    w_aligned_data = {i_wdata[15:0], i_wdata[15:0]};
                    if (w_addr_lsb[1] == 1'b0) w_byte_we = 4'b0011;
                    else                       w_byte_we = 4'b1100;
                end
                3'b010: begin // SW
                    w_aligned_data = i_wdata;
                    w_byte_we      = 4'b1111;
                end
                default: begin
                    w_aligned_data = 32'b0;
                    w_byte_we      = 4'b0000;
                end
            endcase
        end
    end

    // ----------------------------------------------------
    // 3. 실제 메모리 쓰기 동작
    // ----------------------------------------------------
    always_ff @(posedge clk) begin
        if (w_hit) begin
            if (w_byte_we[0]) ram_0[w_word_addr] <= w_aligned_data[7:0];
            if (w_byte_we[1]) ram_1[w_word_addr] <= w_aligned_data[15:8];
            if (w_byte_we[2]) ram_2[w_word_addr] <= w_aligned_data[23:16];
            if (w_byte_we[3]) ram_3[w_word_addr] <= w_aligned_data[31:24];
        end
    end

    // ----------------------------------------------------
    // 4. 메모리 읽기
    // ----------------------------------------------------
    always_comb begin
        if (w_hit) begin
            w_mem_word = {
                ram_3[w_word_addr], ram_2[w_word_addr], ram_1[w_word_addr], ram_0[w_word_addr]
            };
        end else begin
            w_mem_word = 32'h00000000;
        end
    end

    // ----------------------------------------------------
    // 5. Load 정렬/부호확장 (기존 방식 유지)
    // ----------------------------------------------------
    always_comb begin
        o_rdata = 32'h00000000;

        if (w_hit) begin
            case (i_funct3)
                3'b000: begin // LB
                    case (w_addr_lsb)
                        2'b00: o_rdata = {{24{w_mem_word[7]}},  w_mem_word[7:0]};
                        2'b01: o_rdata = {{24{w_mem_word[15]}}, w_mem_word[15:8]};
                        2'b10: o_rdata = {{24{w_mem_word[23]}}, w_mem_word[23:16]};
                        2'b11: o_rdata = {{24{w_mem_word[31]}}, w_mem_word[31:24]};
                    endcase
                end

                3'b001: begin // LH
                    if (w_addr_lsb[1] == 1'b0) o_rdata = {{16{w_mem_word[15]}}, w_mem_word[15:0]};
                    else                       o_rdata = {{16{w_mem_word[31]}}, w_mem_word[31:16]};
                end

                3'b010: begin // LW
                    o_rdata = w_mem_word;
                end

                3'b100: begin // LBU
                    case (w_addr_lsb)
                        2'b00: o_rdata = {24'b0, w_mem_word[7:0]};
                        2'b01: o_rdata = {24'b0, w_mem_word[15:8]};
                        2'b10: o_rdata = {24'b0, w_mem_word[23:16]};
                        2'b11: o_rdata = {24'b0, w_mem_word[31:24]};
                    endcase
                end

                3'b101: begin // LHU
                    if (w_addr_lsb[1] == 1'b0) o_rdata = {16'b0, w_mem_word[15:0]};
                    else                       o_rdata = {16'b0, w_mem_word[31:16]};
                end

                default: begin
                    o_rdata = w_mem_word;
                end
            endcase
        end
    end

endmodule