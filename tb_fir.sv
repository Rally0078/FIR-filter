`timescale 1ns / 1ps

module tb_fir;

    localparam time CLK_PERIOD  = 10ns; // 100 MHz clock
    localparam int  NUM_SAMPLES = 708;

    logic               clk;
    logic               rst;
    logic               in_valid;
    logic signed [11:0] in_sample;
    logic               out_valid;
    logic signed [15:0] out_sample;

    logic [11:0] in_mem  [0:NUM_SAMPLES-1];
    logic [15:0] exp_mem [0:NUM_SAMPLES-1];
    int n_out  = 0;
    int errors = 0;

    fir uut (.*);
    int out_fd;
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    initial begin
        out_fd = $fopen("actual.hex", "w");
        if (out_fd == 0) begin
            $fatal(1, "Failed to open actual.hex for writing.");
        end
        $readmemh("in.hex", in_mem);
        $readmemh("expected.hex", exp_mem);
    end

    initial begin
        $dumpfile("tb_fir.vcd");
        $dumpvars(0, tb_fir);

        rst       = 1'b1;
        in_valid  = 1'b0;
        in_sample = '0;
        repeat (2) @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        for (int i = 0; i < NUM_SAMPLES; i++) begin
            @(negedge clk);
            in_valid  = 1'b1;
            in_sample = in_mem[i];
        end

        @(negedge clk);
        in_valid  = 1'b0;
        in_sample = '0;

        repeat (5) @(posedge clk);

        if (n_out != NUM_SAMPLES) begin
            $warning("Expected %0d outputs, but got %0d.", NUM_SAMPLES, n_out);
        end

        if (errors == 0 && n_out == NUM_SAMPLES) begin
            $display("PASS: All %0d samples matched expected.hex!", n_out);
        end else begin
            $error("FAIL: Found %0d mismatches out of %0d outputs.", errors, n_out);
        end

        $finish;
    end

    always @(posedge clk) begin
        if (out_valid) begin
            $fdisplay(out_fd, "%04h", out_sample);
            if (out_sample !== exp_mem[n_out]) begin
                $display("ERROR: MISMATCH n=%0d got=%h exp=%h", n_out, out_sample, exp_mem[n_out]);
                errors++;
            end
            n_out++;
        end
    end

endmodule