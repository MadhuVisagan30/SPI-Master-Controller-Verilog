/*
eYRC26-27: Logic Quest
Task 2A: SPI Master Module
Description : Parameterizable SPI master controller supporting all 4 SPI
              modes (via CPOL/CPHA), configurable bit order (MSB/LSB
              first), and configurable word length. Derives SCLK by
              dividing down the 50MHz input clock (HALF_PERIOD sets the
              divide ratio). On `start`, shifts tx_data out on MOSI while
              simultaneously shifting MISO into rx_data; `busy` is high
              for the duration and `cs_out` is driven low for the transfer.
Parameters:
  CPOL             - Clock polarity (0: idle low, 1: idle high)        [default: 0]
  CPHA             - Clock phase (0: sample leading edge,
                      1: sample trailing edge)                        [default: 0]
  LSB_FIRST        - Bit order (0: MSB first, 1: LSB first)           [default: 0]
  SPI_WORD_LENGTH  - Number of bits per transfer                      [default: 8]
  HALF_PERIOD      - clk_50MHz cycles per SCLK half-period.
                      SCLK freq = 50MHz / (2 x HALF_PERIOD)           [default: 25 -> 1MHz]
Ports:
  clk_50MHz    (in )  1 bit               - System clock (50MHz)
  rst_n        (in )  1 bit               - Active-low async reset
  start        (in )  1 bit               - Pulse high (sampled in IDLE) to begin transfer
  tx_data      (in )  SPI_WORD_LENGTH     - Data word to transmit on MOSI
  miso_input   (in )  1 bit               - Serial data in from SPI slave
  sclk_out     (out)  1 bit               - SPI serial clock, idles at CPOL
  cs_out       (out)  1 bit               - Chip select, active-low during transfer
  mosi_output  (out)  1 bit               - Serial data out to SPI slave
  rx_data      (out)  SPI_WORD_LENGTH     - Data received from MISO (valid once busy=0)
  busy         (out)  1 bit               - High for the duration of an active transfer
*/

module t2a_spi
#(
    parameter CPOL             = 1'b0,
    parameter CPHA             = 1'b0,
    parameter LSB_FIRST        = 1'b0,
    parameter SPI_WORD_LENGTH  = 8,
    parameter HALF_PERIOD      = 25   // clk_50MHz cycles per half sclk period
)
(
    input wire clk_50MHz,
    input wire rst_n,

    input wire start,
    input wire [SPI_WORD_LENGTH-1:0] tx_data,
    input wire miso_input,

    output reg sclk_out,
    output reg cs_out,
    output reg mosi_output,

    output reg [SPI_WORD_LENGTH-1:0] rx_data,
    output reg busy
);

//////////////////DO NOT MAKE ANY CHANGES ABOVE THIS LINE //////////////////


// State machine states
localparam IDLE     = 2'b00;
localparam TRANSFER = 2'b01;
localparam DONE     = 2'b10;

reg [1:0] state;

// Transmit and receive buffers
reg [SPI_WORD_LENGTH-1:0] tx_buffer;
reg [SPI_WORD_LENGTH-1:0] rx_buffer;

// Timing counter: counts system-clock cycles within one bit
reg [$clog2(2*HALF_PERIOD)-1:0] cycle_count;

// Bit counter: tracks the bit currently being transferred
reg [$clog2(SPI_WORD_LENGTH)-1:0] bit_count;

// Internal clock and receive controls
reg [SPI_WORD_LENGTH-1:0] rx_next;

reg first_half;

reg last_sampled;

wire [$clog2(SPI_WORD_LENGTH)-1:0] tx_bit_index;

assign tx_bit_index = LSB_FIRST
                    ? bit_count
                    : SPI_WORD_LENGTH - 1 - bit_count;
						  
// Detect SCLK transition points
wire sclk_edge =
    (cycle_count == HALF_PERIOD - 1) ||
    (cycle_count == 2 * HALF_PERIOD - 1);

wire leading_edge  = sclk_edge && (sclk_out == CPOL);
wire trailing_edge = sclk_edge && (sclk_out != CPOL);

wire sample_edge = CPHA ? trailing_edge : leading_edge;

wire shift_edge = CPHA ? leading_edge : trailing_edge;

wire last_bit = (bit_count == SPI_WORD_LENGTH - 1);
wire transfer_done = CPHA
                   ? (sample_edge && last_bit)
                   : (shift_edge && last_sampled);
									
always @(*) begin
    rx_next = rx_buffer;
    if (sample_edge)
        rx_next[tx_bit_index] = miso_input;
end

always @(posedge clk_50MHz or negedge rst_n) begin
    if (!rst_n) begin
		  last_sampled <= 1'b0;
		  
		  first_half <= 1'b0;
        state       <= IDLE;
        cycle_count <= 0;
        bit_count   <= 0;

        tx_buffer   <= 0;
        rx_buffer   <= 0;
        rx_data     <= 0;

        sclk_out <= CPOL;
        cs_out      <= 1;
        mosi_output <= 0;
        busy        <= 0;

    end
    else begin
        case (state)

            IDLE: begin
                // Keep the SPI interface idle
                sclk_out <= CPOL;
                cs_out      <= 1;
                busy        <= 0;
                

                // Reset counters between transfers
                cycle_count <= 0;
                bit_count   <= 0;

                if (start) begin
							
						  last_sampled <= 1'b0;
                    // Capture the word and prepare its MSB
                    tx_buffer   <= tx_data;
                    mosi_output <= tx_data[LSB_FIRST ? 0 : SPI_WORD_LENGTH-1];

                    // Begin the transfer
                    cs_out      <= 0;
                    busy        <= 1;
                    rx_buffer   <= 0;
						  
						  first_half <= 1'b1;

                    state       <= TRANSFER;
                end
            end

            TRANSFER: begin
				if (first_half) begin
					first_half  <= 1'b0;
					cycle_count <= 0;
				end else begin
				// Toggle SCLK at each half-period boundary
				if ((cycle_count == HALF_PERIOD - 1) ||
					(cycle_count == 2 * HALF_PERIOD - 1))
					sclk_out <= ~sclk_out;
					
				// Sample the incoming bit into its correct position
				if (sample_edge) begin
					rx_buffer[tx_bit_index] <= miso_input;
				if (last_bit)
					last_sampled <= 1'b1;
				end	
				// Shift MOSI on the selected edge
				if (shift_edge && (bit_count != 0) &&
					(bit_count < SPI_WORD_LENGTH))
						
						mosi_output <= tx_buffer[LSB_FIRST ? bit_count :
                         SPI_WORD_LENGTH - 1 - bit_count];

				if (sample_edge && (bit_count < SPI_WORD_LENGTH - 1))
						bit_count <= bit_count + 1'b1;
				if (transfer_done) begin
					state   <= IDLE;
					cs_out  <= 1'b1;
					busy    <= 1'b0;
					rx_data <= rx_next;
				end
            // Advance the timing counter
				if (cycle_count == (2 * HALF_PERIOD - 1))
					cycle_count <= 0;
				else
					cycle_count <= cycle_count + 1'b1;
            end
				end

            DONE: begin
					rx_data <= rx_buffer;
					cs_out  <= 1'b1;
					busy    <= 1'b0;
					state   <= IDLE;
				end

            default: begin
                state <= IDLE;
            end

        endcase
    end
end

//////////////////DO NOT MAKE ANY CHANGES BELOW THIS LINE //////////////////

endmodule