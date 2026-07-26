`timescale 1ns / 1ps

module Top_datapath (
    input clk,
    input rst,

    input [31:0] i_instr_data,
    input [31:0] i_mem_r_data,
    input [ 4:0] i_ra1,
    input [ 4:0] i_ra2,
    input [ 4:0] i_wa,
    input        i_rf_we,
    input [ 3:0] i_alu_control,
    input        i_alusrc,
    input [ 2:0] i_write_back,
    input        i_branch,
    input [31:0] i_pc_data,
    input        i_jal,
    input        i_jalr,

    output logic [31:0] o_pc_next,
    output [31:0] o_rd2,
    output [31:0] o_alu

);

    logic [31:0] w_alu_data;
    logic [31:0] w_rd1, w_rd2;
    logic [31:0] w_mux;
    logic [31:0] w_imme;
    logic [31:0] w_write_back;

    assign o_rd2 = w_rd2;
    assign o_alu = w_alu_data;

    logic        w_b_taken;  // 비교기 결과
    logic        w_pc_src;  // 최종 PC 점프 여부 (Branch & b_taken)
    logic [31:0] w_pc_target;  // 계산된 점프 목적지 주소
    logic [31:0] w_pc_plus_4;

    assign w_pc_plus_4 = i_pc_data + 4;
    assign w_pc_target = i_pc_data + w_imme;
    assign w_pc_src    = i_branch & w_b_taken; // 점프 조건 성립 확인




    logic w_take_jal;
    assign w_take_jal = i_jal | (i_branch & w_b_taken); // 점프거나, 분기조건이 맞거나

    // PC 입력 MUX
    always_comb begin
        if (i_jalr) begin
            o_pc_next = {w_alu_data[31:1], 1'b0};
        end else if (w_take_jal) begin
            o_pc_next = w_pc_target;
        end else begin
            o_pc_next = w_pc_plus_4;
        end
    end

    register_file U_REG_FILE (
        .clk    (clk),
        .rst    (rst),
        .i_ra1  (i_ra1),
        .i_ra2  (i_ra2),
        .i_wa   (i_wa),
        .i_we   (i_rf_we),
        .i_wdata(w_write_back),
        .o_rd1  (w_rd1),
        .o_rd2  (w_rd2)
    );

    imm_extender U_ImmExted (
        .i_imm_data(i_instr_data),
        .o_imm_data(w_imme)
    );

    mux2x1 U_MUX_ALUSRC (
        // sel = 0이면 rd2값 출력
        .i_a       (w_rd2),
        .i_b       (w_imme),
        .i_sel     (i_alusrc),
        .o_mux_data(w_mux)
    );

    alu U_ALU (
        .i_a          (w_rd1),
        .i_b          (w_mux),
        .i_alu_control(i_alu_control),
        .o_alu_data   (w_alu_data)
    );

    branch_cmp U_BRANCH_COM (
        .i_a      (w_rd1),                // RD1
        .i_b      (w_rd2),                // RD2
        .i_funct3 (i_instr_data[14:12]),  // 분기 조건 (beq, bne, blt 등)
        .o_b_taken(w_b_taken)             // 조건 만족 시 1 (Branch Taken)
    );

    always_comb begin
        w_write_back = w_alu_data;
        case (i_write_back)
            3'b000: w_write_back = w_alu_data;  // 0: R, I 타입 (ALU 결과)
            3'b001:
            w_write_back = i_mem_r_data;  // 1: Load 타입 (메모리 읽기)
            3'b010: w_write_back = w_imme;  // 2: LUI (상수 직접 쓰기)
            3'b011: w_write_back = w_pc_target;  // 3: AUIPC (PC + Imm)
            3'b100:
            w_write_back = w_pc_plus_4;  // 4: JAL, JALR (돌아올 주소)
        endcase
    end


endmodule
