// ---------------------------------------------------------------------------
// UART Receiver
// Uses 16x oversampling (rx_tick) to sample each bit at its mid-point.
// Deframes the packet and flags parity / stop-bit (framing) errors.
// parity_type: 2'b00 = none, 2'b01 = even, 2'b10 = odd
// ---------------------------------------------------------------------------

module uart_rx #(
    parameter DATA_BITS = 8
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  rx_tick,       // 16x baud tick from baud_gen
    input  wire                  rx,            // serial input line
    input  wire [1:0]            parity_type,
    output reg  [DATA_BITS-1:0]  rx_data,
    output reg                   rx_done,       // 1-cycle pulse, data valid
    output reg                   parity_error,
    output reg                   frame_error    // stop bit not found
);

    localparam IDLE   = 3'd0,
               START  = 3'd1,
               DATA   = 3'd2,
               PARITY = 3'd3,
               STOP   = 3'd4;

    reg [2:0]            state;
    reg [3:0]            sample_count;   // counts 0-15 within each bit
    reg [3:0]            bit_index;
    reg [DATA_BITS-1:0]  shift_reg;
    reg                  parity_calc;
    reg                  parity_rx;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= IDLE;
            sample_count <= 0;
            bit_index    <= 0;
            shift_reg    <= 0;
            rx_data      <= 0;
            rx_done      <= 1'b0;
            parity_error <= 1'b0;
            frame_error  <= 1'b0;
            parity_calc  <= 1'b0;
            parity_rx    <= 1'b0;
        end else begin
            rx_done <= 1'b0;

            case (state)
                IDLE: begin
                    sample_count <= 0;
                    if (rx == 1'b0) state <= START;   // falling edge = start bit
                end

                // confirm the start bit is real at its mid-point (count 7)
                START: if (rx_tick) begin
                    if (sample_count == 4'd7) begin
                        if (rx == 1'b0) begin
                            sample_count <= 0;
                            bit_index    <= 0;
                            parity_calc  <= 1'b0;
                            state        <= DATA;
                        end else begin
                            state <= IDLE;             // false start / glitch
                        end
                    end else begin
                        sample_count <= sample_count + 1'b1;
                    end
                end

                DATA: if (rx_tick) begin
                    if (sample_count == 4'd15) begin
                        sample_count          <= 0;
                        shift_reg[bit_index]  <= rx;   // sample mid-bit
                        parity_calc           <= parity_calc ^ rx;
                        if (bit_index == DATA_BITS - 1)
                            state <= (parity_type == 2'b00) ? STOP : PARITY;
                        else
                            bit_index <= bit_index + 1'b1;
                    end else begin
                        sample_count <= sample_count + 1'b1;
                    end
                end

                PARITY: if (rx_tick) begin
                    if (sample_count == 4'd15) begin
                        sample_count <= 0;
                        parity_rx    <= rx;
                        state        <= STOP;
                    end else begin
                        sample_count <= sample_count + 1'b1;
                    end
                end

                STOP: if (rx_tick) begin
                    if (sample_count == 4'd15) begin
                        rx_data     <= shift_reg;
                        frame_error <= (rx != 1'b1);        // stop bit must be high

                        if (parity_type == 2'b01)           // even
                            parity_error <= (parity_rx != parity_calc);
                        else if (parity_type == 2'b10)      // odd
                            parity_error <= (parity_rx != ~parity_calc);
                        else
                            parity_error <= 1'b0;

                        rx_done <= 1'b1;
                        state   <= IDLE;
                    end else begin
                        sample_count <= sample_count + 1'b1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
