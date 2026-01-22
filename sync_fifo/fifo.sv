`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer     : Yusuf SUR
// Email        : yusuf.sur@sabanciuniv.edu
//////////////////////////////////////////////////////////////////////////////////


module fifo #(
    parameter DATA_WIDTH = 64,
    parameter DEPTH = 21,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)(
    input  logic                    clk,
    input  logic                    rst,
    
    input  logic                    wr_en,
    input  logic [DATA_WIDTH-1:0]   wr_data,
    output logic                    full,
    
    input  logic                    rd_en,
    output logic [DATA_WIDTH-1:0]   rd_data,
    output logic                    empty
);

    logic [DATA_WIDTH-1:0] fifo_mem [0:DEPTH-1];
    logic [ADDR_WIDTH-1:0] wr_ptr, rd_ptr;
    logic [$clog2(DEPTH+1)-1:0] count;

    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
        end else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b10: begin // write only
                    fifo_mem[wr_ptr] <= wr_data;
                    wr_ptr <= (wr_ptr == DEPTH-1) ? 0 : wr_ptr + 1;
                    count  <= count + 1;
                end
                2'b01: begin // read only
                    rd_ptr <= (rd_ptr == DEPTH-1) ? 0 : rd_ptr + 1;
                    count  <= count - 1;
                end
                2'b11: begin // simultaneous read and write
                    fifo_mem[wr_ptr] <= wr_data;
                    wr_ptr <= (wr_ptr == DEPTH-1) ? 0 : wr_ptr + 1;
                    rd_ptr <= (rd_ptr == DEPTH-1) ? 0 : rd_ptr + 1;               
                end
            endcase
        end
    end

    assign rd_data = fifo_mem[rd_ptr];

endmodule
