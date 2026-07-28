// ---------------------------------------------------------------------------
// UART Transmitter
// Frame format: 1 start bit | DATA_BITS data bits | optional parity | 1 stop
// parity_type: 2'b00 = none, 2'b01 = even, 2'b10 = odd
// ---------------------------------------------------------------------------

module uart_tx #(
    parameter DATA_BITS = 8
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  tx_tick,       // 1x baud tick from baud_gen
    input  wire                  tx_start,      // pulse high to start sending
    input  wire [DATA_BITS-1:0]  tx_data,
    input  wire [1:0]            parity_type,
    output reg                   tx,            // serial output line
    output reg                   tx_busy,
    output reg                   tx_done        // 1-cycle pulse when frame sent
);

    localparam IDLE   = 3'd0,
               START  = 3'd1,
               DATA   = 3'd2,
               PARITY = 3'd3,
               STOP   = 3'd4;

    reg [2:0]            state;
    reg [3:0]            bit_index;
    reg [DATA_BITS-1:0]  shift_reg;
    reg                  parity_bit;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            tx         <= 1'b1;   // idle line is high
            tx_busy    <= 1'b0;
            tx_done    <= 1'b0;
            bit_index  <= 0;
            shift_reg  <= 0;
            parity_bit <= 0;
        end else begin
            tx_done <= 1'b0;

            case (state)
                IDLE: begin
                    tx      <= 1'b1;
                    tx_busy <= 1'b0;
                    if (tx_start) begin
                        shift_reg  <= tx_data;
                        parity_bit <= ^tx_data;   // even-parity XOR of the data
                        tx_busy    <= 1'b1;
                        state      <= START;
                    end
                end

                START: if (tx_tick) begin
                    tx        <= 1'b0;            // start bit
                    bit_index <= 0;
                    state     <= DATA;
                end

                DATA: if (tx_tick) begin
                    tx        <= shift_reg[0];
                    shift_reg <= shift_reg >> 1;
                    if (bit_index == DATA_BITS - 1)
                        state <= (parity_type == 2'b00) ? STOP : PARITY;
                    else
                        bit_index <= bit_index + 1'b1;
                end

                PARITY: if (tx_tick) begin
                    // odd parity = invert of even parity
                    tx    <= (parity_type == 2'b10) ? ~parity_bit : parity_bit;
                    state <= STOP;
                end

                STOP: if (tx_tick) begin
                    tx      <= 1'b1;              // stop bit
                    tx_busy <= 1'b0;
                    tx_done <= 1'b1;
                    state   <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
