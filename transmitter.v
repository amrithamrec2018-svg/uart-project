//baud rate
module baud_gen #(
  parameter CLK_FREQ  = 50_000_000,
  parameter BAUD_RATE = 115200
)(                          ////   
  input  clk, rst_n,
  output reg tick16
);
 localparam DIVISOR = CLK_FREQ / (BAUD_RATE * 16);// (50,000,000 / (115,200 × 16)), DIVISOR evaluates to integer 27.
 reg [$clog2(DIVISOR)-1:0] cnt;    // (for 27, \(\lceil \log_2(27) \rceil = 5\), creating a 5-bit register [4:0]).
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin 
    cnt <= 0; tick16 <= 0; 
     end
    else if (cnt == DIVISOR-1) begin 
     cnt <= 0; tick16 <= 1; 
     end
    else begin
      cnt <= cnt + 1; tick16 <= 0;
     end
  end
endmodule





//transmitter
module uart_tx(
  input clk, rst_n, tick16, tx_start,
  input [7:0] tx_data,
  output reg tx, tx_busy
);
  localparam IDLE=0, START=1, DATA=2, STOP=3;
  reg [1:0] state;
  reg [3:0] tcnt;
  reg [2:0] idx;
  reg [7:0] sh;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin state<=IDLE; tx<=1; tx_busy<=0; tcnt<=0; idx<=0; end
    else case (state)
      IDLE: begin
        tx<=1; tcnt<=0; idx<=0;
        if (tx_start) begin sh<=tx_data; tx_busy<=1; state<=START; end
        else tx_busy<=0;
      end
      START: begin
        tx<=0;
        if (tick16) begin
          if (tcnt==15) begin tcnt<=0; state<=DATA; end
          else tcnt<=tcnt+1;
        end
      end
      DATA: begin
        tx<=sh[idx];
        if (tick16) begin
          if (tcnt==15) begin
            tcnt<=0;
            if (idx==7) state<=STOP; else idx<=idx+1;
          end else tcnt<=tcnt+1;
        end
      end
      STOP: begin
        tx<=1;
        if (tick16) begin
          if (tcnt==15) begin tcnt<=0; tx_busy<=0; state<=IDLE; end
          else tcnt<=tcnt+1;
        end
      end
    endcase
  end
endmodule



//receiver
module uart_rx(
  input clk, rst_n, tick16, rx,
  output reg [7:0] rx_data,
  output reg rx_valid
);
  localparam IDLE=0, START=1, DATA=2, STOP=3;
  reg rx_m, rx_s;
  reg [1:0] state;
  reg [3:0] tcnt;
  reg [2:0] idx;

  always @(posedge clk) begin rx_m<=rx; rx_s<=rx_m; end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin state<=IDLE; rx_valid<=0; tcnt<=0; idx<=0; rx_data<=0; end
    else begin
      rx_valid<=0;
      case (state)
        IDLE: begin
          tcnt<=0; idx<=0;
          if (!rx_s) state<=START;
        end
        START: if (tick16) begin
          if (tcnt==7) begin
            tcnt<=0;
            state <= rx_s ? IDLE : DATA;
          end else tcnt<=tcnt+1;
        end
        DATA: if (tick16) begin
          if (tcnt==15) begin
            tcnt<=0;
            rx_data[idx]<=rx_s;
            if (idx==7) state<=STOP; else idx<=idx+1;
          end else tcnt<=tcnt+1;
        end
        STOP: if (tick16) begin
          if (tcnt==15) begin tcnt<=0; rx_valid<=1; state<=IDLE; end
          else tcnt<=tcnt+1;
        end
      endcase
    end
  end
endmodule
    

//topmodule
module uart_top #(parameter CLK_FREQ=50_000_000, BAUD_RATE=115200)(
  input clk, rst_n, tx_start,
  input [7:0] tx_data,
  output [7:0] rx_data,
  output rx_valid, tx_busy
);
  wire tick16, line;
  baud_gen #(CLK_FREQ, BAUD_RATE) bg(clk, rst_n, tick16);
  uart_tx tx_i(clk, rst_n, tick16, tx_start, tx_data, line, tx_busy);
  uart_rx rx_i(clk, rst_n, tick16, line, rx_data, rx_valid);
endmodule
