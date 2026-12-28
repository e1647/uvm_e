/* Copyright (c) 2012 Cadence Design Systems, Inc. All rights reserved worldwide. */
`timescale 1ns/1ns

module vr_ad_top;
   
   reg [15:0] r1;
   reg [15:0] r2;

   reg [7:0]  f1;
   reg [7:0]  f2;
   reg [7:0]  f3;
   reg [7:0]  f4;
   reg [7:0]  f5;
   reg [7:0]  f6;
   reg [7:0]  f7;
   reg [7:0]  f8;
   
 
   reg vr_ad_clk;
   initial 
      begin
 	 vr_ad_clk = 0;
      end
   always #1 vr_ad_clk = ~vr_ad_clk;
endmodule
