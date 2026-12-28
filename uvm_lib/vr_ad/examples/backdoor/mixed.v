/* Copyright (c) 2006 Cadence Design Systems, Inc. All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME */
module vlg_module (clk,xor_in1,xor_in2,xor_out);
   input     clk;
   input     xor_in1,xor_in2;    
   output    xor_out;        
   reg       xor_out;
   reg [31:0] r3;
   reg [31:0] r4;
   
   always @(posedge clk) begin 
      xor_out = (xor_in1 ^ xor_in2);
   end
   
endmodule

