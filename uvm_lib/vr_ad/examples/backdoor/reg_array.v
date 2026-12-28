/* Copyright (c) 2006 Cadence Design Systems, Inc. All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME */
`timescale 1ns/1ns

module vr_ad_top;
   
   reg [63:0] regs [3:0];
 
   reg vr_ad_clk;
   initial 
      begin
 	 vr_ad_clk = 0;
      end
   always #1 vr_ad_clk = ~vr_ad_clk;
endmodule
