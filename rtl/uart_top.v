// ---------------------------------------------------------------------------
// UART Top Module
// Wires the transmitter's serial line directly to the receiver's serial
// line, so the design can be verified end-to-end purely in simulation
// (no external hardware needed).
// ---------------------------------------------------------------------------

module uart_top #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 9600,
    parameter DATA_BITS = 8
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire                  a_tx_start,
    input  wire [DATA_BITS-1:0]  a_tx_data,
    input  wire [1:0]            parity_type,

    output wire [DATA_BITS-1:0]  b_rx_data,
    output wire                  b_rx_done,
    output wire                  b_parity_error,
    output wire                  b_frame_error,

    output wire                  a_tx_busy,
    output wire                  a_tx_done
);

    wire tx_tick, rx_tick;
    wire serial_line;   // Tx output connected straight to Rx input

    baud_gen #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_baud_gen (
        .clk    (clk),
        .rst_n  (rst_n),
        .tx_tick(tx_tick),
        .rx_tick(rx_tick)
    );

    uart_tx #(
        .DATA_BITS(DATA_BITS)
    ) u_uart_tx (
        .clk        (clk),
        .rst_n      (rst_n),
        .tx_tick    (tx_tick),
        .tx_start   (a_tx_start),
        .tx_data    (a_tx_data),
        .parity_type(parity_type),
        .tx         (serial_line),
        .tx_busy    (a_tx_busy),
        .tx_done    (a_tx_done)
    );

    uart_rx #(
        .DATA_BITS(DATA_BITS)
    ) u_uart_rx (
        .clk         (clk),
        .rst_n       (rst_n),
        .rx_tick     (rx_tick),
        .rx          (serial_line),
        .parity_type (parity_type),
        .rx_data     (b_rx_data),
        .rx_done     (b_rx_done),
        .parity_error(b_parity_error),
        .frame_error (b_frame_error)
    );

endmodule
