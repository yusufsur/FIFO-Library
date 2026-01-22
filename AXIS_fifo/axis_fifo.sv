`timescale 1ns / 1ps

///////////////////////////////////////////////////////////////////////////////
// AXI-Stream FIFO
//
// Description:
//   Lightweight FIFO for AXI-Stream backpressure handling.
//   Uses count-based (credit) mechanism for full/empty detection.
//
// Features:
//   - Synchronous FIFO with configurable depth
//   - AXI-Stream compliant (tvalid/tready/tlast)
//   - Count-based full and empty flags
//
// Engineer     : Yusuf SUR
// Email        : yusuf.sur@sabanciuniv.edu
///////////////////////////////////////////////////////////////////////////////

module axis_fifo #(
    parameter DATA_WIDTH = 256,
    parameter DEPTH      = 32,
    parameter ADDR_WIDTH = $clog2(DEPTH)
  )(
    input  logic                    clk,
    input  logic                    rst_n,

    // AXI-Stream Slave
    input  logic [DATA_WIDTH-1:0]   s_axis_tdata,
    input  logic                    s_axis_tvalid,
    output logic                    s_axis_tready,
    input  logic                    s_axis_tlast,

    // AXI-Stream Master
    output logic [DATA_WIDTH-1:0]   m_axis_tdata,
    output logic                    m_axis_tvalid,
    input  logic                    m_axis_tready,
    output logic                    m_axis_tlast,

    // Status
    output logic                    fifo_empty,
    output logic                    fifo_full
  );

  // Memory: DATA_WIDTH + 1 bit for tlast
  logic [DATA_WIDTH:0] fifo_mem [0:DEPTH-1];
  logic [ADDR_WIDTH-1:0] wr_ptr, rd_ptr;
  logic [$clog2(DEPTH+1)-1:0] count;

  // Full/Empty using count (credit-based)
  assign fifo_empty = (count == 0);
  assign fifo_full  = (count == DEPTH);

  // Write/Read enable signals
  wire wr_en = s_axis_tvalid && !fifo_full;
  wire rd_en = m_axis_tvalid && m_axis_tready;

  // Combined write/read logic with count management
  always_ff @(posedge clk or negedge rst_n)
  begin
    if (!rst_n)
    begin
      wr_ptr <= '0;
      rd_ptr <= '0;
      count  <= '0;
      for (int i = 0; i < DEPTH; i++)
      begin
        fifo_mem[i] <= '0;
      end
    end
    else
    begin
      case ({wr_en, rd_en})
        2'b10:
        begin // write only
          fifo_mem[wr_ptr] <= {s_axis_tlast, s_axis_tdata};
          wr_ptr <= (wr_ptr == DEPTH-1) ? '0 : wr_ptr + 1;
          count  <= count + 1;
        end
        2'b01:
        begin // read only
          rd_ptr <= (rd_ptr == DEPTH-1) ? '0 : rd_ptr + 1;
          count  <= count - 1;
        end
        2'b11:
        begin // simultaneous read and write
          fifo_mem[wr_ptr] <= {s_axis_tlast, s_axis_tdata};
          wr_ptr <= (wr_ptr == DEPTH-1) ? '0 : wr_ptr + 1;
          rd_ptr <= (rd_ptr == DEPTH-1) ? '0 : rd_ptr + 1;
          // count stays the same
        end
        default:
          ; // 2'b00: no operation
      endcase
    end
  end

  // Output Assignment
  assign m_axis_tdata  = fifo_mem[rd_ptr][DATA_WIDTH-1:0];
  assign m_axis_tlast  = fifo_mem[rd_ptr][DATA_WIDTH];
  assign m_axis_tvalid = !fifo_empty;
  assign s_axis_tready = !fifo_full;

endmodule