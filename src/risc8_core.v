`timescale 1ns/1ps

module risc8_core (
    input  wire        clk,
    input  wire        rst_n,
    output wire [7:0]  pc_out,
    input  wire [15:0] instr_in,
    output wire [7:0]  mem_addr,
    output wire [7:0]  mem_wdata,
    output wire        mem_we,
    output wire        mem_re,
    input  wire [7:0]  mem_rdata,
    output wire        halted
);

    /* verilator lint_off UNUSEDPARAM */
    localparam OP_NOP  = 4'h0,
               OP_ADD  = 4'h1,
               OP_SUB  = 4'h2,
               OP_AND  = 4'h3,
               OP_OR   = 4'h4,
               OP_XOR  = 4'h5,
               OP_SHL  = 4'h6,
               OP_SHR  = 4'h7,
               OP_LDI  = 4'h8,
               OP_ADDI = 4'h9,
               OP_LD   = 4'hA,
               OP_ST   = 4'hB,
               OP_BEQZ = 4'hC,
               OP_BNEZ = 4'hD,
               OP_JMP  = 4'hE,
               OP_HALT = 4'hF;
    /* verilator lint_on UNUSEDPARAM */

    localparam S_FETCH  = 2'd0,
               S_DECODE = 2'd1,
               S_EXEC   = 2'd2,
               S_HALT   = 2'd3;

    reg  [1:0]  state;
    reg  [7:0]  pc;
    reg  [15:0] ir;
    reg  [7:0]  opa;
    reg  [7:0]  opb;

    wire [3:0] op  = ir[15:12];
    wire [2:0] rd  = ir[11:9];
    wire [2:0] rs1 = ir[8:6];
    wire [2:0] rs2 = ir[5:3];
    wire [7:0] imm = ir[7:0];

    wire exec = (state == S_EXEC);

    wire       is_rtype  = (op >= OP_ADD) && (op <= OP_SHR);
    wire [2:0] raddr_b   = is_rtype ? rs2 : rd;
    wire [7:0] rdata_a;
    wire [7:0] rdata_b;
    wire       reg_we    = exec && (op >= OP_ADD) && (op <= OP_LD);
    wire [7:0] alu_y;
    wire [7:0] reg_wdata = (op == OP_LD) ? mem_rdata : alu_y;

    regfile u_regfile (
        .clk     (clk),
        .rst_n   (rst_n),
        .we      (reg_we),
        .waddr   (rd),
        .wdata   (reg_wdata),
        .raddr_a (rs1),
        .rdata_a (rdata_a),
        .raddr_b (raddr_b),
        .rdata_b (rdata_b)
    );

    wire [7:0] opa_next = (op == OP_ADDI) ? rdata_b : rdata_a;
    wire [7:0] opb_next = ((op == OP_LDI) || (op == OP_ADDI)) ? imm : rdata_b;

    alu u_alu (
        .op (op),
        .a  (opa),
        .b  (opb),
        .y  (alu_y)
    );

    assign mem_addr  = opa;
    assign mem_wdata = opb;
    assign mem_we    = exec && (op == OP_ST);
    assign mem_re    = exec && (op == OP_LD);

    wire rd_is_zero  = (opb == 8'h00);
    wire take_branch = (op == OP_JMP) ||
                       ((op == OP_BEQZ) && rd_is_zero) ||
                       ((op == OP_BNEZ) && !rd_is_zero);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_FETCH;
            pc    <= 8'h00;
            ir    <= 16'h0000;
            opa   <= 8'h00;
            opb   <= 8'h00;
        end else begin
            case (state)
                S_FETCH: begin
                    ir    <= instr_in;
                    pc    <= pc + 8'd1;
                    state <= S_DECODE;
                end
                S_DECODE: begin
                    opa   <= opa_next;
                    opb   <= opb_next;
                    state <= S_EXEC;
                end
                S_EXEC: begin
                    if (take_branch) begin
                        pc <= imm;
                    end
                    if (op == OP_HALT) begin
                        state <= S_HALT;
                    end else begin
                        state <= S_FETCH;
                    end
                end
                default: begin
                    state <= S_HALT;
                end
            endcase
        end
    end

    assign pc_out = pc;
    assign halted = (state == S_HALT);

endmodule