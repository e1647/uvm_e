/* Copyright (c) 2006 Cadence Design Systems, Inc. All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME */
// top.v 
     module top; 
         reg clk; 
         reg wen; 
      
         reg [7:0]  sram [100:0]; 
         reg [31:0] sram4 [100:0]; 
         reg [31:0] r0;
         reg [31:0] r1;
         reg [31:0] r2;
         reg [31:0] r3;
         reg [31:0] r4;
         initial begin 
             clk = 0; 
             wen = 0; 
             #25 wen = 1; 
             forever #50 clk = ~clk; 
         end 
      
     endmodule 
