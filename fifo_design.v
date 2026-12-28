`timescale 1ns/1ps
// Synchronous FIFO: single clock, synchronous active-high reset.
// DEPTH = 2**ADDR_WIDTH, so pointers wrap naturally.
module fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
) (
    input  wire                  clk,
    input  wire                  rst,    // synchronous, active high
    input  wire                  wr_en,  // write request
    input  wire                  rd_en,  // read request
    input  wire [DATA_WIDTH-1:0] din,
    output reg  [DATA_WIDTH-1:0] dout,   // registered: valid after the read edge
    output wire                  full,
    output wire                  empty
);
    localparam DEPTH = 1 << ADDR_WIDTH;    // derived, cannot be mismatched

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];  // storage
    reg [ADDR_WIDTH-1:0] wr_ptr;           // next location to write
    reg [ADDR_WIDTH-1:0] rd_ptr;           // next location to read
    reg [ADDR_WIDTH:0]   count;            // 0..DEPTH, so one extra bit

    // Flags are combinational decodes of count.
    assign full  = (count == DEPTH[ADDR_WIDTH:0]);
    assign empty = (count == {(ADDR_WIDTH+1){1'b0}});

    // A request is accepted only if it is legal in the CURRENT state.
    // Full  + read + write: read accepted, write rejected.
    // Empty + read + write: write accepted, read rejected.
    wire do_write = wr_en && !full;
    wire do_read  = rd_en && !empty;

    // Memory write port (memory is not reset).
    always @(posedge clk) begin
        if (!rst && do_write)
            mem[wr_ptr] <= din;
    end

    // Write pointer: wraps 7 -> 0 by binary overflow.
    always @(posedge clk) begin
        if (rst)
            wr_ptr <= {ADDR_WIDTH{1'b0}};
        else if (do_write)
            wr_ptr <= wr_ptr + 1'b1;
    end

    // Read pointer and output register.
    always @(posedge clk) begin
        if (rst) begin
            rd_ptr <= {ADDR_WIDTH{1'b0}};
            dout   <= {DATA_WIDTH{1'b0}};
        end else if (do_read) begin
            dout   <= mem[rd_ptr];
            rd_ptr <= rd_ptr + 1'b1;
        end
    end

    // Occupancy counter.
    always @(posedge clk) begin
        if (rst)
            count <= {(ADDR_WIDTH+1){1'b0}};
        else begin
            case ({do_write, do_read})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;       // both or neither
            endcase
        end
    end
endmodule
