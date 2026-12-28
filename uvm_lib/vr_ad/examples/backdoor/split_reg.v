/* Copyright (c) 2006 Cadence Design Systems, Inc. All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME */
`timescale 1ns/1ns

module vr_ad_top;
   
   // Register R1 contains the following fields
   reg [3:0] f1;
   reg [3:0] f2;
   reg [7:0] f3;

   // Register R2 contains the following fields
   reg [3:0] f4;
   reg [3:0] f5;
   reg [3:0] f6;
        
   
 
   reg vr_ad_clk;
   initial 
      begin
 	 vr_ad_clk = 0;
      end
   always #1 vr_ad_clk = ~vr_ad_clk;
endmodule
