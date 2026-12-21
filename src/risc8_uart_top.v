`timescale 1ns/1ps

module risc8_uart_top #(
    parameter CLKS_PER_BIT = 1736
) (
    input  wire clk,
    input  wire rst_n,
    input  wire uart_rx,
    output wire uart_tx,
    output wire halted
);

    wire [7:0]  pc;
    wire [15:0] instr;
    wire [7:0]  mem_addr;
    wire [7:0]  mem_wdata;
    wire [7:0]  mem_rdata;
    wire        mem_we;
    wire        mem_re;

    risc8_core u_core (
        .clk       (clk),
        .rst_n     (rst_n),
        .pc_out    (pc),
        .instr_in  (instr),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_we    (mem_we),
        .mem_re    (mem_re),
        .mem_rdata (mem_rdata),
        .halted    (halted)
    );

    prog_rom u_rom (
        .addr (pc),
        .data (instr)
    );

    wire sel_ram    = (mem_addr[7:4] == 4'h0);
    wire sel_txdata = (mem_addr == 8'hF0);
    wire sel_status = (mem_addr == 8'hF1);
    wire sel_rxdata = (mem_addr == 8'hF2);

    wire [7:0] ram_rdata;

    data_ram u_ram (
        .clk   (clk),
        .we    (mem_we && sel_ram),
        .addr  (mem_addr[3:0]),
        .wdata (mem_wdata),
        .rdata (ram_rdata)
    );

    wire tx_busy;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_uart_tx (
        .clk   (clk),
        .rst_n (rst_n),
        .start (mem_we && sel_txdata),
        .data  (mem_wdata),
        .tx    (uart_tx),
        .busy  (tx_busy)
    );

    wire [7:0] rx_byte;
    wire       rx_done;
    reg  [7:0] rx_buf;
    reg        rx_valid;

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_uart_rx (
        .clk   (clk),
        .rst_n (rst_n),
        .rx    (uart_rx),
        .data  (rx_byte),
        .done  (rx_done)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_buf   <= 8'h00;
            rx_valid <= 1'b0;
        end else if (rx_done) begin
            rx_buf   <= rx_byte;
            rx_valid <= 1'b1;
        end else if (mem_re && sel_rxdata) begin
            rx_valid <= 1'b0;
        end
    end

    assign mem_rdata = sel_ram    ? ram_rdata :
                       sel_status ? {6'b000000, rx_valid, tx_busy} :
                       sel_rxdata ? rx_buf :
                                    8'h00;

endmodule