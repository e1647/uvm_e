/*------------------------------------------------------------------------- 
File name   : xbus_defines.sv
Title       : XBUS definitions
Project     : XBus UVC
Created     : 2015
Description : Types definitions for the XBUS UVCs
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 

`ifndef XBUS_DEFINES__SV
`define XBUS_DEFINES__SV

 `ifndef XBUS_SIZE
   `define XBUS_SIZE 8
`endif
   
`ifndef XBUS_MAX_TRANS_LEN
   `define XBUS_MAX_TRANS_LEN 8
`endif

`ifndef XBUS_ADDR_WIDTH
   `define XBUS_ADDR_WIDTH 16
`endif
   
`ifndef XBUS_CYCLE_DELAY
   `define XBUS_CYCLE_DELAY 10
`endif  

`ifndef XBUS_MAX_ADDR
   `define XBUS_MAX_ADDR 16'h7fff
`endif

   

package xbus_defines_pkg;

   typedef enum bit[1:0] {NOP, READ, WRITE} xbus_read_write;
   typedef bit [7:0] xbus_data_t;

   typedef struct packed  {
                           bit [7:0] [7:0] data;
			   int master_id;
			   int slave_id;
			   int read_write;
			   int transmit_delay;
			   int address;
			   int size;
			   } xbus_simple_trans;   

   typedef struct packed {
			  bit [15:0] address;
			  int read_write;
			  int size;
                          bit [7:0] [7:0] data;
                          bit [7:0] [31:0] wait_states;  
			   } xbus_simple_resp;
   

endpackage   

`endif // XBUS_DEFINES__SV