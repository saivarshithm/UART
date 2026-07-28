`timescale 1ns/1ps

module tb_uart_top;

    parameter CLK_FREQ   = 50_000_000;
    parameter BAUD_RATE  = 9600;
    parameter DATA_BITS  = 8;
    parameter CLK_PERIOD = 20;   // 50 MHz -> 20 ns period

    reg                  clk;
    reg                  rst_n;
    reg                  tx_start;
    reg  [DATA_BITS-1:0] tx_data;
    reg  [1:0]           parity_type;

    wire [DATA_BITS-1:0] rx_data;
    wire                 rx_done;
    wire                 parity_error;
    wire                 frame_error;
    wire                 tx_busy;
    wire                 tx_done;

    integer errors = 0;

    uart_top #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE),
        .DATA_BITS(DATA_BITS)
    ) dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .a_tx_start    (tx_start),
        .a_tx_data     (tx_data),
        .parity_type   (parity_type),
        .b_rx_data     (rx_data),
        .b_rx_done     (rx_done),
        .b_parity_error(parity_error),
        .b_frame_error (frame_error),
        .a_tx_busy     (tx_busy),
        .a_tx_done     (tx_done)
    );

    // Clock generation
    always #(CLK_PERIOD/2) clk = ~clk;

    task send_byte(input [DATA_BITS-1:0] data);
        begin
            @(posedge clk);
            tx_data  <= data;
            tx_start <= 1'b1;
            @(posedge clk);
            tx_start <= 1'b0;

            wait (rx_done == 1'b1);
            @(posedge clk);

            if (rx_data !== data) begin
                $display("FAIL: sent 0x%0h, received 0x%0h", data, rx_data);
                errors = errors + 1;
            end else begin
                $display("PASS: sent 0x%0h, received 0x%0h", data, rx_data);
            end

            if (frame_error)   $display("  -> frame error flagged");
            if (parity_error)  $display("  -> parity error flagged");

            wait (tx_busy == 1'b0);
        end
    endtask

    initial begin
        // Waveform dump for GTKWave analysis
        $dumpfile("uart_sim.vcd");
        $dumpvars(0, tb_uart_top);

        clk         = 0;
        rst_n       = 0;
        tx_start    = 0;
        tx_data     = 0;
        parity_type = 2'b00;   // no parity

        repeat (5) @(posedge clk);
        rst_n = 1;
        repeat (5) @(posedge clk);

        $display("---- No Parity ----");
        send_byte(8'h55);
        send_byte(8'hA3);

        parity_type = 2'b01;   // even parity
        $display("---- Even Parity ----");
        send_byte(8'h0F);

        parity_type = 2'b10;   // odd parity
        $display("---- Odd Parity ----");
        send_byte(8'hFF);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);

        $finish;
    end

endmodule
