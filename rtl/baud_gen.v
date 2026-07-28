// ---------------------------------------------------------------------------
// Baud Rate Generator
// Generates a single-cycle "tx_tick" at the baud rate, and a single-cycle
// "rx_tick" at 16x the baud rate (used by the receiver for oversampling).
// ---------------------------------------------------------------------------

module baud_gen #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 9600
)(
    input  wire clk,
    input  wire rst_n,
    output reg  tx_tick,   // 1x baud rate tick
    output reg  rx_tick    // 16x baud rate tick (oversampling)
);

    localparam TX_DIVISOR = CLK_FREQ / BAUD_RATE;
    localparam RX_DIVISOR = CLK_FREQ / (BAUD_RATE * 16);

    reg [$clog2(TX_DIVISOR):0] tx_count;
    reg [$clog2(RX_DIVISOR):0] rx_count;

    // Tx tick generation
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_count <= 0;
            tx_tick  <= 1'b0;
        end else if (tx_count == TX_DIVISOR - 1) begin
            tx_count <= 0;
            tx_tick  <= 1'b1;
        end else begin
            tx_count <= tx_count + 1'b1;
            tx_tick  <= 1'b0;
        end
    end

    // Rx tick generation (16x oversampling)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_count <= 0;
            rx_tick  <= 1'b0;
        end else if (rx_count == RX_DIVISOR - 1) begin
            rx_count <= 0;
            rx_tick  <= 1'b1;
        end else begin
            rx_count <= rx_count + 1'b1;
            rx_tick  <= 1'b0;
        end
    end

endmodule
