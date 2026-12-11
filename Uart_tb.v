//testbench
`timescale 1ns/1ps

module uart_tb;
  // Small values keep simulation fast: DIVISOR = 1_000_000/(3125*16) = 20
  localparam CLK_FREQ  = 1_000_000;
  localparam BAUD_RATE = 3125;
  localparam CLK_PERIOD = 10;
  localparam BIT_CLKS   = (CLK_FREQ/(BAUD_RATE*16))*16;  // clocks per bit
  localparam FRAME_CLKS = BIT_CLKS*10;                   // start+8+stop

  reg        clk = 0, rst_n = 0, tx_start = 0;
  reg  [7:0] tx_data = 0;
  wire [7:0] rx_data;
  wire       rx_valid, tx_busy;

  integer errors = 0;
  integer i;

  uart_top #(CLK_FREQ, BAUD_RATE) dut (
    .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
    .rx_data(rx_data), .rx_valid(rx_valid), .tx_busy(tx_busy)
  );

  always #(CLK_PERIOD/2) clk = ~clk;

  task send_byte(input [7:0] data);
    begin
      @(posedge clk);
      wait (!tx_busy);
      @(posedge clk);
      tx_data  <= data;
      tx_start <= 1'b1;
      @(posedge clk);
      tx_start <= 1'b0;
    end
  endtask

  task check_byte(input [7:0] expected);
    reg got;
    begin
      got = 0;
      fork : wait_rx
        begin
          @(posedge rx_valid);
          got = 1;
          disable wait_rx;
        end
        begin
          repeat (FRAME_CLKS*2) @(posedge clk);
          disable wait_rx;
        end
      join
      if (!got) begin
        $display("[%0t] FAIL: timeout waiting for 0x%02h", $time, expected);
        errors = errors + 1;
      end else if (rx_data !== expected) begin
        $display("[%0t] FAIL: sent 0x%02h, got 0x%02h", $time, expected, rx_data);
        errors = errors + 1;
      end else
        $display("[%0t] PASS: 0x%02h", $time, expected);
    end
  endtask

  task send_and_check(input [7:0] data);
    begin
      fork
        send_byte(data);
        check_byte(data);
      join
    end
  endtask

  initial begin
    $dumpfile("uart_tb.vcd");
    $dumpvars(0, uart_tb);

    repeat (5) @(posedge clk);
    rst_n = 1;
    repeat (5) @(posedge clk);

    send_and_check(8'hA5);
    send_and_check(8'h41);
    send_and_check(8'h00);
    send_and_check(8'hFF);
    send_and_check(8'h55);

    for (i = 0; i < 10; i = i + 1)
      send_and_check($random);

    repeat (20) @(posedge clk);
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

  initial begin
    #(CLK_PERIOD * FRAME_CLKS * 40);
    $display("GLOBAL TIMEOUT");
    $finish;
  end
endmodule
