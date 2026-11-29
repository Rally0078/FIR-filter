// Direct-form FIR, one output per input sample, matching filter_synthesis.py:
//   y[n] = sat( (sum_k h[k]*x[n-k] + 2^(COEF_FRAC-1)) >>> COEF_FRAC )
// Latency: out_valid pulses 2 clock cycles after the clock edge that accepts in_valid.

`timescale 1ns / 1ps

module fir #(
    parameter TAPS      = 16,
    parameter IN_W      = 12,
    parameter COEF_W    = 16,
    parameter COEF_FRAC = 16,
    parameter OUT_W     = 16,
    parameter ACC_W     = 32,
    parameter COEF_FILE = "coeffs.hex"  // Stored Filter Taps
)(
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      in_valid,   // one-cycle pulse per input sample
    input  wire signed [IN_W-1:0]    in_sample,
    output reg                       out_valid,  // one-cycle pulse per output sample
    output reg  signed [OUT_W-1:0]   out_sample
);
 
    // coefficients, loaded from the file written by the Python script
    reg signed [COEF_W-1:0] coef [0:TAPS-1];
    initial $readmemh(COEF_FILE, coef);
 
    // delay line: x[0] is the newest sample, x[TAPS-1] the oldest
    reg signed [IN_W-1:0] x [0:TAPS-1];         // In this case, there are 16 12 bit inputs
    reg                   v1;                    // "delay line updated" flag, one cycle after in_valid
 
    localparam signed [ACC_W-1:0] ROUND   = (1 << (COEF_FRAC - 1));
    localparam signed [ACC_W-1:0] OUT_MAX =  (1 << (OUT_W - 1)) - 1;
    localparam signed [ACC_W-1:0] OUT_MIN = -(1 << (OUT_W - 1));
    localparam signed [OUT_W-1:0] SAT_POS = {1'b0, {(OUT_W-1){1'b1}}};
    localparam signed [OUT_W-1:0] SAT_NEG = {1'b1, {(OUT_W-1){1'b0}}};
 
    integer i, k;
    reg signed [ACC_W-1:0] acc, rnd;
 
    always @(posedge clk) begin
        if (rst) begin  // Initialize with reset signal
            for (i = 0; i < TAPS; i = i + 1) 
                x[i] <= 0;
            v1         <= 1'b0;
            out_valid  <= 1'b0;
            out_sample <= 0;
        end 
        else begin
            // stage 1: shift in the new sample, only when one arrives
            v1 <= in_valid;
            if (in_valid) begin
                x[0] <= in_sample;
                for (i = 1; i < TAPS; i = i + 1) x[i] <= x[i-1];    // Shift 
            end
 
            // stage 2: multiply-accumulate over the updated delay line, round, saturate
            out_valid <= v1;
            if (v1) begin
                acc = 0;
                for (k = 0; k < TAPS; k = k + 1)
                    acc = acc + x[k] * coef[k];          // signed * signed, sign-extended to ACC_W
                rnd = (acc + ROUND) >>> COEF_FRAC;       // arithmetic shift on a signed value
                // Handle Saturated values
                if      (rnd > OUT_MAX) out_sample <= SAT_POS;
                else if (rnd < OUT_MIN) out_sample <= SAT_NEG;
                else                    out_sample <= rnd[OUT_W-1:0];
            end
        end
    end
endmodule
