`timescale 1ns / 1ps
// 조건이 맞는지 확인하고 PC를 어디로 Jump시킬지 정하는 컨트롤 패스
// ALU(데이터패스)와 분리 시키는 것이 옳다.
module branch_cmp (
    input  [31:0] i_a,       // RD1
    input  [31:0] i_b,       // RD2
    input  [ 2:0] i_funct3,  // 분기 조건 (beq, bne, blt 등)
    output logic  o_b_taken  // 조건 만족 시 1 (Branch Taken)
);
    always_comb begin
        o_b_taken = 1'b0;
        case (i_funct3)
            3'b000: o_b_taken = (i_a == i_b);                   // BEQ
            3'b001: o_b_taken = (i_a != i_b);                   // BNE
            3'b100: o_b_taken = ($signed(i_a) < $signed(i_b));  // BLT (부호 있음)
            3'b101: o_b_taken = ($signed(i_a) >= $signed(i_b)); // BGE (부호 있음)
            3'b110: o_b_taken = (i_a < i_b);                    // BLTU (부호 없음)
            3'b111: o_b_taken = (i_a >= i_b);                   // BGEU (부호 없음)
            default: o_b_taken = 1'b0;
        endcase
    end
endmodule