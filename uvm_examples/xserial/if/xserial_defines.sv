/*------------------------------------------------------------------------- 
File name   : XSERIAL_defines.sv
Title       : XSERIAL definitions
Project     : XSERIAL UVC
Created     : 2015
Description : Types definitions for the XSERIAL UVCs
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 
`ifndef XSERIAL_DEFINES__SV
`define XSERIAL_DEFINES__SV

package xserial_defines_pkg;


   typedef struct packed  {
   bit start_bit;
   bit [11:0] payload;
   bit parity ;
   bit stop_bit ;
   } xserial_simple_frame;
   
endpackage   

`endif // XSERIAL_DEFINES__SV