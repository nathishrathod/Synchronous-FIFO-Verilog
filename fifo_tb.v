`timescale 1ns/1ps
// Self-checking testbench: a reference queue predicts every output.
module fifo_tb;
    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 3;
    localparam DEPTH = 1 << ADDR_WIDTH;

    reg                   clk;
    reg                   rst, wr_en, rd_en;
    reg  [DATA_WIDTH-1:0] din;
    wire [DATA_WIDTH-1:0] dout;
    wire                  full, empty;

    fifo #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (
        .clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
        .din(din), .dout(dout), .full(full), .empty(empty));

    initial clk = 1'b0;
    /* verilator lint_off BLKSEQ */
    always #5 clk = ~clk;              // 10 ns period
    /* verilator lint_on BLKSEQ */

    // Reference model
    reg [DATA_WIDTH-1:0] ref_q [0:DEPTH-1];
    reg [DATA_WIDTH-1:0] exp_dout;
    integer head, tail, occ;
    integer errors, checks, test_errors, i;
    /* verilator lint_off UNUSEDSIGNAL */
    reg [31:0] rnd;                    // one random word per cycle
    /* verilator lint_on UNUSEDSIGNAL */

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [8*8-1:0] name;
        begin
            checks = checks + 1;
            if (actual !== expected) begin
                errors = errors + 1;
                $display("  MISMATCH t=%0t %0s: got %0h, expected %0h",
                         $time, name, actual, expected);
            end
        end
    endtask

    // Drive one clock cycle, update the model, compare everything.
    task cycle;
        input                  r;
        input                  w;
        input                  rd;
        input [DATA_WIDTH-1:0] d;
        reg do_w, do_r;
        begin
            @(negedge clk);            // drive away from the sampling edge
            rst = r; wr_en = w; rd_en = rd; din = d;
            do_w = !r && w  && (occ < DEPTH);
            do_r = !r && rd && (occ > 0);
            @(posedge clk);
            #1;                        // let non-blocking updates settle
            if (r) begin
                head = 0; tail = 0; occ = 0; exp_dout = 0;
            end else begin
                if (do_r) begin
                    exp_dout = ref_q[head];
                    head = (head + 1) % DEPTH;
                    occ  = occ - 1;
                end
                if (do_w) begin
                    ref_q[tail] = d;
                    tail = (tail + 1) % DEPTH;
                    occ  = occ + 1;
                end
            end
            check({24'd0, dout},       {24'd0, exp_dout},       "dout");
            check({31'd0, full},       {31'd0, occ == DEPTH},   "full");
            check({31'd0, empty},      {31'd0, occ == 0},       "empty");
            check({28'd0, dut.count},  occ,                     "count");
            check({29'd0, dut.wr_ptr}, tail,                    "wr_ptr");
            check({29'd0, dut.rd_ptr}, head,                    "rd_ptr");
        end
    endtask

    task reset_dut;
        begin
            cycle(1, 0, 0, 0);
            cycle(1, 0, 0, 0);
        end
    endtask

    task report;
        input [8*32-1:0] name;
        begin
            if (errors == test_errors) $display("PASS : %0s", name);
            else                       $display("FAIL : %0s", name);
            test_errors = errors;
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, fifo_tb);
        errors = 0; checks = 0; test_errors = 0;
        head = 0; tail = 0; occ = 0; exp_dout = 0;
        rst = 0; wr_en = 0; rd_en = 0; din = 0;

        reset_dut;                               report("01 Reset");
        cycle(0, 1, 0, 8'hA5);                   report("02 Single write");
        cycle(0, 0, 1, 8'h00);                   report("03 Single read");

        for (i = 0; i < 5; i = i + 1) cycle(0, 1, 0, 8'h10 + i[7:0]);
        report("04 Consecutive writes");
        for (i = 0; i < 5; i = i + 1) cycle(0, 0, 1, 8'h00);
        report("05 Consecutive reads");

        reset_dut;
        for (i = 0; i < DEPTH; i = i + 1) cycle(0, 1, 0, 8'h20 + i[7:0]);
        check({31'd0, full}, 1, "full");         report("06 Full condition");
        cycle(0, 1, 0, 8'hFF);                   report("09 Overflow attempt");
        cycle(0, 1, 1, 8'hEE);                   report("11a Read+write when full");

        while (occ > 0) cycle(0, 0, 1, 8'h00);
        check({31'd0, empty}, 1, "empty");       report("07 Empty condition");
        cycle(0, 0, 1, 8'h00);                   report("10 Underflow attempt");
        cycle(0, 1, 1, 8'h3C);                   report("11b Read+write when empty");

        cycle(0, 1, 0, 8'h3D);
        for (i = 0; i < 4; i = i + 1) cycle(0, 1, 1, 8'h40 + i[7:0]);
        report("11c Read+write when partial");

        reset_dut;
        for (i = 0; i < 6; i = i + 1) cycle(0, 1, 0, 8'h50 + i[7:0]);
        for (i = 0; i < 6; i = i + 1) cycle(0, 0, 1, 8'h00);
        for (i = 0; i < 6; i = i + 1) cycle(0, 1, 0, 8'h60 + i[7:0]);
        for (i = 0; i < 6; i = i + 1) cycle(0, 0, 1, 8'h00);
        report("08 Pointer wraparound");

        reset_dut;
        for (i = 0; i < 2000; i = i + 1) begin
            rnd = $random;             // bits: [7:0] data, [8] wr, [9] rd, [16:10] rare reset
            cycle(rnd[16:10] == 7'd0, rnd[8], rnd[9], rnd[7:0]);
        end
        report("12 Random read/write");

        $display("Checks: %0d   Errors: %0d", checks, errors);
        if (errors == 0) $display("RESULT: ALL TESTS PASSED");
        else             $display("RESULT: TEST FAILED");
        $finish;
    end
endmodule
