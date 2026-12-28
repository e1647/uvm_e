//----------------------------------------------------------------------
// File        : sv_checker.sv
//
// Description : 
//               Demonstraitng how one can connect from SV to the 
//               vr_ad to TLM api.
//
//               
//
//   Copyright 2014 Cadence Design Systems, Inc.
//   All Rights Reserved Worldwide
//
//   Licensed under the Apache License, Version 2.0 (the
//   "License"); you may not use this file except in
//   compliance with the License.  You may obtain a copy of
//   the License at
//
//       http://www.apache.org/licenses/LICENSE-2.0
//
//   Unless required by applicable law or agreed to in
//   writing, software distributed under the License is
//   distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
//   CONDITIONS OF ANY KIND, either express or implied.  See
//   the License for the specific language governing
//   permissions and limitations under the License.
//----------------------------------------------------------------------

import uvm_pkg::*;
import ml_uvm::*;
`include "vr_ad_tlm_ext.svh"


class my_checker extends uvm_component;
   string path_to_e_env;
   static uvm_report_object reporter = new("my_checker");

 
   // monitoring ports
   //
   uvm_nonblocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) get_mem_data;
   uvm_nonblocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) get_reg_value;

   // driving 
   uvm_blocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) rw_mem;
   uvm_blocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) rw_reg;
  
   
     
   function new(string name, uvm_component parent);
      super.new(name, parent);     
   endfunction // new

   
   function void build();
      path_to_e_env = {"sys.env."}; 
      
      get_mem_data = new("get_mem_data", this);
      get_reg_value = new("get_reg_value", this);
      rw_mem = new ("rw_mem", this);
      rw_reg = new ("rw_reg", this);      
   endfunction // void


   function void connect_phase(uvm_phase phase);      
      super.connect_phase(phase);
      
      ml_uvm::connect(get_mem_data, "sys.vr_ad_tlm_if.get_mem_data",
		       "vr_ad_ml_data_request","vr_ad_ml_response"); 
      ml_uvm::connect(get_reg_value, "sys.vr_ad_tlm_if.get_reg_value",
		      "vr_ad_ml_data_request","vr_ad_ml_response");
      ml_uvm::connect(rw_mem, "sys.vr_ad_tlm_if.rw_mem_data", 
		      "vr_ad_ml_request","vr_ad_ml_response");
      ml_uvm::connect(rw_reg, "sys.vr_ad_tlm_if.rw_reg_value",
		      "vr_ad_ml_request","vr_ad_ml_response");     
    endfunction // void
  


   // Test scenario:
   // Getting data from vr_ad
   task run_phase(uvm_phase phase);
      vr_ad_ml_request r;
      vr_ad_ml_response c;
      bit res;
      phase.raise_objection(this);

      r = new;
      c = new;
      r.data = new[1];      
      r.size = 1;
      
      
      // Get mem:
      // Get one byte from map ONE address 0
      r.address = 0;
      res = get_mem_data.nb_transport(r, c);      
      $display("Map ONE, Address 0. Result : %d. Expected data - 0xa; SV got data  %h \n", 
	       c.res, c.data[0]);

      if (c.res != VR_AD_ACCESS_OK) 
	uvm_report_error("vr_ad_tlm", "Access not ok %h");				     
				    
      
      if (c.data[0] != 10) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map ONE, Address 0. Expected data - 0, got data %h",
				   c.data[0]));
       
      // Get mem:
      // Get four bytes from map TWO address 100
      r.name_path = {"TWO"};
      r.address = 100;
      r.size = 4;
 
      res = get_mem_data.nb_transport(r, c);
      $display("Map TWO, address 100. Result - %d. Expected data - {0x01;0x02;0x03;0x04}; SV got data  %h %h %h %h \n",
	       c.res, c.data[0], c.data[1], c.data[2], c.data[3]);
      if (c.data[0]!=1) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map TWO, Address 100. Expected data - 1, got data %h",
				   c.data[0]));
      if (c.data[3]!=4) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map TWO, Address 100. Expected data - 4, got data %h",
				   c.data[3]));
      
      if (c.res != VR_AD_ACCESS_OK) 
	uvm_report_error("vr_ad_tlm", "Access not okdata %h");				     
				    ;

      // Get reg:

      $display("SV gets reg (from e model)");
      r.address = 0;
      r.size = 1;
      r.data = new[1];
      r.name_path = {path_to_e_env, "reg_file1.reg_0"};     
      res = get_reg_value.nb_transport(r, c);
      
      
      $display("Reg_0. Result %d. Expected data - 0x13;SV got value   %h ", c.res, c.data[0]);
      if (c.data[0]!=8'h13) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_0 after reset. Expected data - 0x13, got data %h",
				   c.data[0]));

      r.name_path = {"SAMPLE REG_1"};     
      r.size = 8; 
      res = get_reg_value.nb_transport(r, c);
      $display("Reg_1. Result %d. Expected data - 0x1a2b3c4d5e6f7a8b SV got value -  %h%h%h%h%h%h%h%h ",
	       c.res, c.data[7], c.data[6],c.data[5], c.data[4],c.data[3], 
	       c.data[2],c.data[1], c.data[0] );
      if (c.data[1]!=8'h7a) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 after reset. Expected data - 0x7a, got data %h",
				   c.data[1]));
      if (c.data[3]!=8'h5e) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 after reset. Expected data - 0x5e, got data %h",
				   c.data[3]));
      if (c.data[5]!=8'h3c) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 after reset. Expected data - 0x3c, got data %h",
				   c.data[5]));

      r.name_path = {path_to_e_env, "reg_file1.regs_2[0]"};     
      r.size = 4; 
      
      res = get_reg_value.nb_transport(r, c);
      $display("Reg_2. Expected data - 0x3456789a; SV got value -  %h%h%h%h ",
	       c.data[3], c.data[2], c.data[1], c.data[0]);
      if (c.data[3]!=8'h34) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x34, got data %h",
				   c.data[3]));
      if (c.data[2]!=8'h56) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x56, got data %h",
				   c.data[2]));
      if (c.data[1]!=8'h78) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x78, got data %h",
				   c.data[1]));
      if (c.data[0]!=8'h9a) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x9a, got data %h",
				   c.data[0]));

      r.name_path = {path_to_e_env, "reg_file2.regs_2[0]"};     
      r.size = 4; 
      
      res = get_reg_value.nb_transport(r, c);
      $display("Reg_2. Expected data - 0x3456789a; SV got value -  %h%h%h%h ", 
	       c.data[3], c.data[2], c.data[1], c.data[0]);

      if (c.data[3]!=8'h34) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x34, got data %h",
				   c.data[3]));
      if (c.data[2]!=8'h56) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x56, got data %h",
				   c.data[2]));
      if (c.data[1]!=8'h78) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x78, got data %h",
				   c.data[1]));
      if (c.data[0]!=8'h9a) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 after reset. Expected data - 0x9a, got data %h",
				   c.data[0]));

      
      // drive read/write the DUT memory
      r.data = new[4];
      r.data[0] = 102;
      r.data[1] = 85;
      r.data[2] = 68;
      r.data[3] = 51;
      
      r.address = 200;
      r.size = 4;
      r.direction = VR_AD_WRITE;
      
      $display("\n\nSV asking vr_ad to drive WRITE transaction to DUT mem address 200");
      
      rw_mem.transport(r,c);

      $display("\n\nSV asking vr_ad to drive READ transaction to DUT mem address 200");
      r.direction = VR_AD_READ;
      rw_mem.transport(r,c);

      $display("Read memory, expected data is 0x66554433; Read %h%h%h%h", 
	       c.data[0], c.data[1], c.data[2], c.data[3]);
      if (c.data[0]!=8'h66) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("memory read via bust. Expected data - 0x66, read data %h",
				   c.data[0]));
      if (c.data[3]!=8'h33) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("memory read via bust. Expected data - 0x3, read data %h",
				   c.data[3]));


      // drive read/write the DUT registers 

      // pass the e path of the register
      $display("\n\nSV asking vr_ad to drive WRITE/READ transaction to register reg_file1.regs_2[1]");
      r.name_path = {path_to_e_env, "reg_file1.regs_2[1]"};
      r.data = new[4];
      r.data[0] = 171;
      r.data[1] = 205;
      r.data[2] = 171;
      r.data[3] = 205;
      r.direction = VR_AD_WRITE;
      
      rw_reg.transport(r,c);

      r.direction = VR_AD_READ;
      rw_reg.transport(r,c);
      $display("Read regs_2[1], expected data is 0xabcdabcd; Read %h%h%h%h\n",
	       c.data[0], c.data[1], c.data[2], c.data[3]);

      
      if (c.data[0]!=8'hab) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REGS_2 read via bus. Expected data - 0xab, read data %h",
				   c.data[0]));
      if (c.data[2]!=8'hab) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REGS_2 read via bus. Expected data - 0xab, read data %h",
				   c.data[2]));

       // pass the kind of the reg file + the kind of register

      $display("\n\nSV asking vr_ad to drive WRITE/READ transaction to SAMPLE reg file, to a REG_0 register");

      r.name_path = {"SAMPLE REG_0"};
      r.data = new [1];
      r.data[0] = 238;
      r.size = 1;
      r.direction = VR_AD_WRITE;
      rw_reg.transport(r,c);

      r.direction = VR_AD_READ;
      rw_reg.transport(r,c);
      $display("Read reg_0, expected data is 0xee; Read %h\n", c.data[0]);

      if (c.data[0]!=8'hee) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_0 read via bus. Expected data - 0xee, read data %h",
				   c.data[0]));


      // read reg as memory:
      // read address 0 (reg_0)
      r.data = new [1];
      r.address =  32'h400;
      r.size = 1;
      r.direction = VR_AD_READ;

      rw_mem.transport(r,c);
      $display("Read memory address 0, reg_0, expected data is 0xee; Read %h\n",
	       c.data[0]);
      if (c.data[0]!=8'hee) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_0 read via bus. Expected data - 0xee, read data %h",
				   c.data[0]));

      $display("\nTHE END\n\n");
      #10 phase.drop_objection(this);
      
   endtask
   
endclass // my_checker




class test extends uvm_component;

   `uvm_component_utils(test)

     my_checker my_checker;
   
   function new(string name, uvm_component parent);
      super.new(name, parent);
   endfunction
   
   function void build();
      my_checker = new("my_checker", this);
   endfunction // void

   

   task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      
      #1000 phase.drop_objection(this);
   endtask
endclass

//----------------------------------------------------------------------
// top
//----------------------------------------------------------------------
module svtop;


    reg clk = 0;
   always #5 clk = !clk;

  
endmodule // svtop