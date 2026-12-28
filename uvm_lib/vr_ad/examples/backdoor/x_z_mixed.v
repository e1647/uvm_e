/* Copyright (c) 2013 Cadence Design Systems, Inc. All rights reserved worldwide. */
module vlg_module (clk,xor_in1,xor_in2,xor_out);
   input     clk;
   input     xor_in1,xor_in2;    
   output    xor_out;        
   reg       xor_out;
   reg [31:0] r3;
   reg [31:0] r4;
   
   initial
      r4[31:8] = 0;
   
   always @(posedge clk) begin 
      xor_out = (xor_in1 ^ xor_in2);
   end
   
endmodule

