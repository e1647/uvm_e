//----------------------------------------------------------------------
// File        : sv_seqer.sv
//
// Description : Dummy sequencer - getting requests for read/write
//               activities, from the vr_ad seq-er.   
//
//               Demonstraitng how one can connect the vr_ad to a
//               sequeencer implemented in another language.
//
//               Since only the interface to the vr_ad is important 
//               here, no items are really sent.
//
//               Search for >>>> for relevant pieces of code
//
//----------------------------------------------------------------------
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
/////`include "uvm_macros.svh"
import ml_uvm::*;
// >>>> import the data items definitions
`include "vr_ad_tlm_ext.svh"


// The sequence item

class bus_trans extends uvm_sequence_item;
   
   bit [11:0] addr;
   bit [7:0]  data;

   `uvm_object_utils_begin(bus_trans)   
     `uvm_field_int(addr,UVM_DEFAULT)
     `uvm_field_int(data,UVM_DEFAULT)
   `uvm_field_utils_end
   	  
   
   function new(string name="");
      super.new(name);
   endfunction
endclass // bus_trans



// The sequencer:

class bus_sequencer extends uvm_sequencer #(bus_trans);

   // >>>> instantiate the port
   // Get requests for read/write from the vr_ad, create bus transactions,
   // and execute.
   
   uvm_blocking_transport_imp #(vr_ad_ml_request, vr_ad_ml_response, bus_sequencer) get_vr_ad_req;

   
   `uvm_component_utils(bus_sequencer)

   function new(input string name, uvm_component parent=null);
      super.new(name, parent);
      get_vr_ad_req = new("get_vr_ad_req", this);
   endfunction : new


   // >>> define the port as external interface
   function void connect();
     ml_uvm::external_if(get_vr_ad_req, "vr_ad_ml_request"); 
   endfunction 

   // >>>> implement the transport. get the request for read/write, and act accordingly
   virtual task transport(input vr_ad_ml_request r, 
                         output  vr_ad_ml_response c);
      byte unsigned data[];
      /// actually now should create bus_trans based on the data we got and pass it to the driver
      #10;
      c = new;
      
      c.res = VR_AD_FAIL;
      
      if (r.direction == VR_AD_WRITE)  begin
	 $display("SV: Got request to write address %h with data %h", r.address, r.data[0]);
      end
      
      if (r.direction == VR_AD_READ)
	 $display("SV: Got request to read address %h ", r.address);
	// update "read" data. we realy fake it here. 
	begin
	   case (r.address)
	     32'h100 : begin
		// reg_0
		$display("SV: Driver read data 0x3333 from address 0x100");
		c = new;
		c.data = new[2];
		c.data[0] = 8'h33;
		c.data[1] = 8'h33;
		c.size = 2;
		c.res = VR_AD_ACCESS_OK;
	     end
	     32'h400 : begin
		// reg_0
		$display("SV: Driver read data 0x45 from address 0x400");
		c.data = new[1];
		c.data[0] = 8'h45;
		c.size = 1;
		c.res = VR_AD_ACCESS_OK;		
	     end
	     32'h408 : begin
		// reg_1
		$display("SV: Driver read data 0x0011223344556677 from address 0x408");
		c.data = new[8];
		for (int i = 0; i < 8; i++) begin
		   c.data[i] = i;
		end
		c.size = 8;		
		c.res = VR_AD_ACCESS_OK;
	     end 
	   endcase // case(r.address)
	end
      

      // update read transactions
      
   endtask
   
endclass : bus_sequencer


// The driver






class test extends uvm_component;
   
   `uvm_component_utils(test)

     bus_sequencer bus_sequencer;
  /////   bus_driver bus_driver;
   
     function new(string name, uvm_component parent);
	super.new(name, parent);
     endfunction
   
   virtual function void build_phase(uvm_phase phase);
      //bus_sequencer = type_id::create("bus_sequencer", this);
      //bus_driver = type_id::create("bus_driver", this);
      bus_sequencer = new("bus_sequencer", this);
    ////  bus_driver = new("bus_driver", this);
   endfunction // build
 

   virtual function void connect_phase(uvm_phase phase);
   ////   bus_driver.seq_item_port.connect(bus_sequencer.seq_item_export);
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