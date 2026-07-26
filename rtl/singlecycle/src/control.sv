`timescale 1ns / 1ps
module control (
    input        [6:0] i_funct7,
    input        [2:0] i_funct3,
    input        [6:0] i_opcode,
    output logic       o_rf_we,
    output logic [3:0] o_alu_control,
    output logic       o_alusrc,
    output logic       o_mem_data_we,
    output logic [2:0] o_funct3,
    output logic [2:0] o_write_back,
    output logic       o_branch,
    output logic       o_jal,       
    output logic       o_jalr        
);

    // 명령어 Opcode 정의
    typedef enum logic [6:0] {
        R_TYPE      = 7'b011_0011,
        I_TYPE_ALU  = 7'b001_0011,
        S_TYPE      = 7'b010_0011,
        I_TYPE_LOAD = 7'b000_0011,
        B_TYPE      = 7'b110_0011,
        I_TYPE_JALR = 7'b110_0111,
        J_TYPE      = 7'b110_1111,
        U_TYPE_LUI  = 7'b011_0111, 
        U_TYPE_AUIPC= 7'b001_0111  
    } instruction;

    always_comb begin
        o_rf_we       = 1'b0;
        o_mem_data_we = 1'b0;
        o_branch      = 1'b0;
        o_jal        = 1'b0;
        o_jalr        = 1'b0;
        o_alu_control = 4'b0000;
        o_alusrc      = 1'b0;
        o_funct3      = 3'b000;
        o_write_back  = 3'b000;

        case (i_opcode)
            R_TYPE: begin
                o_rf_we       = 1'b1;
                o_alu_control = {i_funct7[5], i_funct3};
                o_alusrc      = 1'b0; // RD2 선택
                // o_funct3 = 3'bx; (메모리, 브랜치 안 쓰므로 Don't Care)
                o_write_back  = 3'b000; // ALU 데이터
            end

            I_TYPE_ALU: begin
                o_rf_we      = 1'b1;
                o_alusrc     = 1'b1;
                o_write_back = 3'b000;

                case (i_funct3)
                    3'b001: o_alu_control = 4'b0001;               // SLLI
                    3'b101: o_alu_control = {i_funct7[5], 3'b101}; // SRLI / SRAI 구분
                    default: o_alu_control = {1'b0, i_funct3};     // ADDI, SLTI, SLTIU, XORI, ORI, ANDI
                endcase
            end

            S_TYPE: begin
                // o_rf_we = 0; o_write_back = 3'bx; (레지스터 안 쓰므로 MUX 경로는 Don't Care)
                o_alu_control = 4'b0000; // 주소 계산용 ADD
                o_alusrc      = 1'b1; // Imm 선택
                o_mem_data_we = 1'b1; // 메모리 쓰기 켜기
                o_funct3      = i_funct3; // 메모리 접근 크기 (SB, SH, SW) 전달
            end

            I_TYPE_LOAD: begin
                o_rf_we       = 1'b1;
                o_alu_control = 4'b0000; // 주소 계산용 ADD
                o_alusrc      = 1'b1; // Imm 선택
                o_funct3      = i_funct3; // 메모리 접근 크기 (LB, LH, LW 등) 전달
                o_write_back  = 3'b001; // 메모리 읽은 데이터
            end

            B_TYPE: begin
                // o_rf_we = 0; o_write_back = 3'bx; 
                // o_alu_control = 4'bx; o_alusrc = 1'bx; (비교기가 따로 있으므로 ALU 전체 Don't Care!)
                o_funct3      = i_funct3; // 비교기로 조건(BEQ, BNE 등) 전달
                o_branch      = 1'b1; // 브랜치 MUX 켜기
            end

            J_TYPE: begin // JAL
                o_rf_we       = 1'b1; // 돌아올 주소 저장
                // o_alu_control = 4'bx; o_alusrc = 1'bx; (덧셈기가 따로 있으므로 ALU 전체 Don't Care!)
                // o_funct3 = 3'bx;
                o_write_back  = 3'b100; // PC + 4 저장
                o_jal        = 1'b1; // 무조건 점프 MUX 켜기
            end

            I_TYPE_JALR: begin // JALR
                o_rf_we       = 1'b1;
                o_alu_control = 4'b0000; // JALR은 ALU로 RS1 + Imm 주소 계산 필수!
                o_alusrc      = 1'b1; // Imm 선택
                // o_funct3 = 3'bx;
                o_write_back  = 3'b100; // PC + 4 저장
                o_jal        = 1'b1;
                o_jalr        = 1'b1; // ALU 결과값으로 점프하도록 MUX 켜기
            end
            
            U_TYPE_LUI: begin
                o_rf_we       = 1'b1;
                // o_alu_control = 4'bx; o_alusrc = 1'bx; (ALU 안 씀)
                o_write_back  = 3'b010; // Imm 직접 저장
            end

            U_TYPE_AUIPC: begin
                o_rf_we       = 1'b1;
                // o_alu_control = 4'bx; o_alusrc = 1'bx; (ALU 안 씀, 전용 덧셈기 사용)
                o_write_back  = 3'b011; // PC + Imm 저장
            end
        endcase
    end

endmodule

/*
module control (
    input        [6:0] i_funct7,
    input        [2:0] i_funct3,
    input        [6:0] i_opcode,
    output logic       o_rf_we,
    output logic [3:0] o_alu_control,
    output logic       o_alusrc,
    output logic       o_mem_data_we,
    output logic [2:0] o_funct3,
    output logic [2:0] o_write_back,
    output logic       o_branch,
    output logic       o_jal,       
    output logic       o_jalr        
);

    // R-type opcode 0110011
    typedef enum logic [7:0] {
        R_TYPE      = 7'b011_0011,
        I_TYPE_ALU  = 7'b001_0011,
        S_TYPE      = 7'b010_0011,
        I_TYPE_LOAD = 7'b000_0011,
        B_TYPE      = 7'b110_0011,
        I_TYPE_JALR = 7'b110_0111,
        J_TYPE      = 7'b110_1111,
        U_TYPE_LUI  = 7'b011_0111, 
        U_TYPE_AUIPC= 7'b001_0111  
    } instruction;

    always_comb begin
        o_rf_we       = 1'b0;
        o_alu_control = 4'd0;
        o_alusrc      = 1'b0;
        o_mem_data_we = 1'b0;
        o_funct3      = 3'b000;
        o_write_back  = 3'b000;
        o_branch      = 1'b0;
        o_jal        = 1'b0;
        o_jalr        = 1'b0;
        case (i_opcode)
            R_TYPE: begin
                o_rf_we       = 1'b1;
                o_alu_control = {i_funct7[5], i_funct3};
                o_alusrc      = 1'b0;
                o_mem_data_we = 1'b0;
                o_funct3      = 3'b000;
                o_write_back  = 3'b000;
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            I_TYPE_ALU: begin
                o_rf_we       = 1'b1;
                o_alu_control = {1'b0, i_funct3};
                o_alusrc      = 1'b1;
                o_mem_data_we = 1'b0;
                o_funct3      = i_funct3;
                o_write_back  = 3'b000;
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            S_TYPE: begin
                o_rf_we       = 1'b0;
                o_alu_control = 4'b0000;
                o_alusrc      = 1'b1;
                o_mem_data_we = 1'b1;
                o_funct3      = i_funct3;
                o_write_back  = 3'b000;
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            I_TYPE_LOAD: begin
                o_rf_we       = 1'b1;            // 레지스터에 값을 써야 함
                o_alu_control = 4'b0000;         // ALU는 주소 계산(ADD)을 해야 함
                o_alusrc      = 1'b1;            // ALU 입력으로 상수(Imm)를 사용
                o_mem_data_we = 1'b0;            // 메모리에 쓰면 안 됨 (읽기만)
                o_funct3      = i_funct3;
                o_write_back  = 3'b001;            // 레지스터에 쓸 데이터는 ALU가 아니라 '메모리'에서 온 값
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            B_TYPE: begin // B_TYPE
                o_rf_we       = 1'b0;
                o_alu_control = 4'd0; // ALU는 안 씀
                o_alusrc      = 1'b0; // ALU 안 쓰니 상관없음
                o_mem_data_we = 1'b0;
                o_funct3      = i_funct3;
                o_write_back  = 3'b000;
                o_branch      = 1'b1; //  분기 명령어 활성화
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            J_TYPE: begin // JAL
                o_rf_we       = 1'b1;     // 돌아올 주소를 레지스터에 써야 함
                o_alu_control = 4'd0;     // 안 씀
                o_alusrc      = 1'b0;     // 안 씀
                o_mem_data_we = 1'b0;     
                o_funct3      = 3'b000;
                o_write_back  = 3'b100;    //  레지스터에 쓸 값은 'PC + 4' 
                o_branch      = 1'b0;
                o_jal        = 1'b1;     //  무조건 점프
                o_jalr        = 1'b0;
            end

            I_TYPE_JALR: begin // JALR
                o_rf_we       = 1'b1;     // 돌아올 주소를 레지스터에 써야 함
                o_alu_control = 4'b0000;  //  ALU로 'RS1 + Imm' 덧셈 수행
                o_alusrc      = 1'b1;     //  ALU 두 번째 입력을 Imm로 선택
                o_mem_data_we = 1'b0;
                o_funct3      = 3'b000;
                o_write_back  = 3'b100;    // 레지스터에 쓸 값은 'PC + 4' 
                o_branch      = 1'b0;
                o_jal        = 1'b1;     //  무조건 점프
                o_jalr        = 1'b1;     //  JALR 모드 켜기
            end
            
            U_TYPE_LUI: begin
                o_rf_we       = 1'b1;     // 레지스터 쓰기 ON
                o_alu_control = 4'd0;
                o_alusrc      = 1'b0;
                o_mem_data_we = 1'b0;
                o_funct3      = 3'b000;
                o_write_back  = 3'b010;   // ★ 2번 경로: Imm 그대로 저장
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end

            U_TYPE_AUIPC: begin
                o_rf_we       = 1'b1;     // 레지스터 쓰기 ON
                o_alu_control = 4'd0;
                o_alusrc      = 1'b0;
                o_mem_data_we = 1'b0;
                o_funct3      = 3'b000;
                o_write_back  = 3'b011;   // ★ 3번 경로: PC + Imm 저장
                o_branch      = 1'b0;
                o_jal        = 1'b0;
                o_jalr        = 1'b0;
            end
            
        endcase
    end

endmodule
*/