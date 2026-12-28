//----------------------------------------------------------------------
// File        : sv_monitor.sv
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
 
   // monitor updating the vr_ad model
   //
   uvm_nonblocking_put_port #(vr_ad_ml_request) put_mem_data;
   uvm_nonblocking_put_port #(vr_ad_ml_request) put_reg_value;
   
   // for sake of checking - get the data, and compare to expected
   //
   uvm_nonblocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) get_mem_data;
   uvm_nonblocking_transport_port #(vr_ad_ml_request, vr_ad_ml_response) get_reg_value;
   
     
   function new(string name, uvm_component parent);
      super.new(name, parent);     
   endfunction // new

   
   function void build();
      
      path_to_e_env = {"sys.env."}; 
      
      put_mem_data = new("put_mem_data", this);
      put_reg_value = new("put_reg_value", this);
      get_mem_data = new("get_mem_data", this);
      get_reg_value = new("get_reg_value", this);
         
   endfunction // void


   function void connect_phase(uvm_phase phase);      

      super.connect_phase(phase);
      
      ml_uvm::connect(put_mem_data, "sys.vr_ad_tlm_if.put_mem_data",
		       "vr_ad_ml_data_request"); 
      ml_uvm::connect(put_reg_value, "sys.vr_ad_tlm_if.put_reg_value",
		      "vr_ad_ml_data_request");

      ml_uvm::connect(get_mem_data, "sys.vr_ad_tlm_if.get_mem_data",
		       "vr_ad_ml_data_request","vr_ad_ml_response"); 
      ml_uvm::connect(get_reg_value, "sys.vr_ad_tlm_if.get_reg_value",
		      "vr_ad_ml_data_request","vr_ad_ml_response");
    endfunction // void
  


   // Test scenario:
   // Updaing/Getting data to/from vr_ad
   task run_phase(uvm_phase phase);
      vr_ad_ml_request r;
      vr_ad_ml_response c;
      bit res;
      phase.raise_objection(this);

      $display("\n run scenario \n");
      
      r = new;
      c = new;
      r.data = new[1];      
      r.size = 1;
      r.direction = VR_AD_WRITE;
      
      // Put to mem

      r.address = 0;
      r.data[0] = 8'h13;
      
      $display("Map ONE. Put 0x13 to address 0");
      res = put_mem_data.try_put(r);
      
      
      // Read mem:
      // Read one byte from map ONE address 0
      r.direction = VR_AD_READ;
      r.address = 0;
      res = get_mem_data.nb_transport(r, c);      
      $display("Map ONE, Address 0. Result : %d. Expected data - 0x13; SV got data  0x%h \n", 
	       c.res, c.data[0]);

      if (c.res != VR_AD_ACCESS_OK) 
	uvm_report_error("vr_ad_tlm", "Access not ok %h");				     
				    
      
      if (c.data[0] != 8'h13) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map ONE, Address 0. Expected data - 0x13, read data 0x%h",
				   c.data[0]));

      
      // Put to mem
      r.direction = VR_AD_WRITE;

      r.name_path = {"TWO"};
      r.address = 100;
      r.size = 4;
      r.data = new[4];
      r.data[0] = 8'h11;
      r.data[1] = 8'h33;
      r.data[2] = 8'h44;
      r.data[3] = 8'h55;

      $display("Map TWO. Put 0x11 0x33 0x44 0x55 to address 100");
      res = put_mem_data.try_put(r);      

      // Get mem:
      // Get four bytes from map TWO address 100
      
      
      res = get_mem_data.nb_transport(r, c);
      $display("Map TWO, address 100. Result - %d. Expected data - {0x11;0x33;0x44;0x55}; SV got data  0x%h 0x%h 0x%h 0x%h \n",
	       c.res, c.data[0], c.data[1], c.data[2], c.data[3]);
      
      if (c.data[0] != 8'h11) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map TWO, Address 100. Expected data - 0x11, got data %h",
				   c.data[0]));
      
      if (c.data[3] != 8'h55) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("Map TWO, Address 100. Expected data - 0x55, got data %h",
				   c.data[3]));
      
      if (c.res != VR_AD_ACCESS_OK) 
	uvm_report_error("vr_ad_tlm", "Access not ok %h");				     
		

		
      // Put to reg    
      r.direction = VR_AD_WRITE;
      r.address = 0;
      r.size = 1;
      r.data = new[1];
      r.data[0] = 8'h77;
      
      r.name_path = {path_to_e_env, "reg_file1.reg_0"};     
      $display("SV put to reg reg_file1.reg_0 the value 0x77 ");
      res = put_reg_value.try_put(r);

      // Get reg:

      $display("SV get reg value (from e model)");
      res = get_reg_value.nb_transport(r, c);
      
      $display("Reg_0. Result %d. Expected data - 0x77;SV got value 0x%h ",
	       c.res, c.data[0]);
      if (c.data[0]!=8'h77) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_0. Expected data - 0x77, got data %h",
				   c.data[0]));

     
      r.direction = VR_AD_WRITE;
      r.name_path = {"SAMPLE REG_1"};     
      r.size = 8;
      r.data = new [8];
      r.data[0] =  8'h35;
      r.data[1] =  8'h46;
      r.data[2] =  8'h57;
      r.data[3] =  8'h68;
      r.data[4] =  8'h13;
      r.data[5] =  8'h24;
      r.data[6] =  8'h79;
      r.data[7] =  8'hac;
      
      $display("SV put to reg reg_file1.reg_0 the value 0x35 0x46 0x57 0x68 ");
      res = put_reg_value.try_put(r);

     
      res = get_reg_value.nb_transport(r, c);
      $display("Reg_1. Result %d. Expected data -  0x35 0x46 0x57 0x68 0x13 0x24 0x79 0xac. SV got value -  %h%h%h%h%h%h%h%h ",
	       c.res, c.data[7], c.data[6],c.data[5], c.data[4],c.data[3], 
	       c.data[2],c.data[1], c.data[0] );
      if (c.data[1]!=8'h46) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 . Expected data - 0x46, got data 0x%h",
				   c.data[1]));
      if (c.data[3]!=8'h68) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 . Expected data - 0x68, got data 0x%h",
				   c.data[3]));
      if (c.data[5]!=8'h24) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_1 . Expected data - 0x24, got data 0x%h",
				   c.data[5]));

      // Put another
      r.name_path = {path_to_e_env, "reg_file2.regs_2[0]"};     
      r.size = 4;
      r.data = new[4];
      r.data[0] =  8'haa;
      r.data[1] =  8'hbb;
      r.data[2] =  8'h77;
      r.data[3] =  8'hfe;
      
      $display("SV put to reg reg_file1.reg_0 the value 0xaa 0xbb 0x77 0xfe  ");
      
      res = put_reg_value.try_put(r);

      res = get_reg_value.nb_transport(r, c);
      $display("Reg_2. Expected data - 0xaa 0xbb 0x77 0xfe ; SV got value -  0x%h 0x%h 0x %h 0x%h ", 
	       c.data[3], c.data[2], c.data[1], c.data[0]);

      if (c.data[3]!=8'hfe) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 . Expected data - 0xfe, got data 0x%h",
				   c.data[3]));
      if (c.data[2]!=8'h77) 
	uvm_report_error("vr_ad_tlm", 
			 $sformatf("REG_2 . Expected data - 0x77, got data 0x%h",
				   c.data[2]));
      
      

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