## UVC MSI mode checksum: 2669812781
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mem_vt.e

Title       : RAM visualization

Created     : 2003

Description : This file contains the implementation of the RAM visualization

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2011 Cadence Design Systems, Inc.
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
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

<'
package vr_ad;

#ifndef STANDARD_E {

import vr_ad_mem_api;
extend MEM'op_mode vr_ad_operation {
   get_stripe_body(s : vt_stripe) is only {
      var tdata: vr_ad_data_t = pack(packing.low,data);
      if not backdoor {
         s.add_box("Address",hex(address),LIGHT_BLUE);
      } else {
         s.add_box("Backdoor",hex(address),LIGHT_BLUE);
      };
      s.add_box(direction,hex(tdata),LIGHT_BLUE);
   };
};
   
struct mem_itr {
   !mem : vr_ad_mem;
   !node_idx : uint;
   !byte_idx : uint;
   !cur_node : vr_ad_mem_node;
   !obj_idx  : uint;
   !ended : bool;
  
      attribute mem deep_copy = reference;

   get_cur_offset() : vr_ad_addr_t is {
      result = mem.mem_nodes[node_idx].offset +
      byte_idx/ mem.addressing_width_in_bytes;
   };
   
   next_node() : vr_ad_mem_node is {
      if mem.mem_nodes[node_idx].data.size() == byte_idx {
         node_idx += 1;
         byte_idx = 0;
      };
      if node_idx < mem.mem_nodes.size() {
         return mem.mem_nodes[node_idx];
      } else {
         ended = TRUE;
      };
   };
   
   init_itr(lmem : vr_ad_mem) is {
      mem = lmem;
      node_idx = 0;
      byte_idx = 0;
      obj_idx  = 0;
      ended = FALSE;
      if mem != NULL and mem.mem_nodes is not empty {
         cur_node = mem.mem_nodes[0];
      } else {
         ended = TRUE;
      };
   };
   
   get_next(size : uint, rslt : list of string, 
    objs : list of vr_ad_mem_obj, bytes_in_line : uint) : vr_ad_addr_t is {
      var start_offset := get_cur_offset();
      result = start_offset - (start_offset % (bytes_in_line/mem.addressing_width_in_bytes));
      var byte_offset : int = 
      (start_offset  * mem.addressing_width_in_bytes) % bytes_in_line - rslt.size();
      
      // Blanks before node
      while byte_offset > 0 {
         rslt.add("----");
          byte_offset -= 1;
         size -= 1; 
      };
      
      while size > 0 and cur_node.data.size() > byte_idx {
         rslt.add(hex(cur_node.data[byte_idx]));
         byte_idx += 1;
         size -= 1;
      };
      // must be before calling next_node()
      var last_offset := get_cur_offset();
      
      while mem.notify_list.size() > obj_idx and 
        mem.notify_list[obj_idx].address >= start_offset and
        mem.notify_list[obj_idx].address < last_offset {
         objs.add(mem.notify_list[obj_idx].mem_obj);
         obj_idx += 1;
      };
      cur_node = next_node();
      // Left at the end
      if size != 0 {
         if cur_node != NULL and
           (get_cur_offset() - last_offset) * mem.addressing_width_in_bytes < size {
            compute get_next(size, rslt, objs, bytes_in_line);
         } else {
            while size != 0 {
               rslt.add("----");
               size -= 1; 
            };
         };
      };
   };
};
   
extend vr_ad_mem {
   visualize() is only {
      var cells : list of string;
      var data : list of string;
      var objs : list of vr_ad_mem_obj;
      var itr : mem_itr = new mem_itr;
      var detail_report : list of string;
      var line_addr : vr_ad_addr_t;
      
      var cols := global.vr_ad_manager.create_detail_col();
      var detail_table := global.vr_ad_manager.create_vt_table(cols);
      detail_table.set_width(75,TRUE);

      var line_size : uint = addressing_width_in_bytes > 4 ? addressing_width_in_bytes : 4;
      
      // Sort the lists first
      mem_nodes = mem_nodes.sort(.offset);
      notify_list = notify_list.sort(.address);
      
      itr.init_itr(me);
      while not itr.ended {
         data.clear();
         objs.clear();
         line_addr = itr.get_next(line_size,data,objs,line_size);
         // Reverse the data, first byte on the right
         data = data.reverse();
         cells.clear();
         cells.add(vt.html_anchor(hex(line_addr),hex(line_addr)));
         for each (o) in objs {
            data.add(
            vt.lnk_command(
             append(vt.instance_to_string(o),".visualize()"),o.to_string()));
         };
         cells.add(str_join(data," "));
         compute detail_table.add_row(cells);
      };
      detail_report.add(append("<center><h2>Memory - ",
       global.vr_ad_manager.lnk_instance(me,short_name()),"</h2></center>"));
      detail_report.add(vt.html_table(detail_table));
      
      var page : VR_AD_PAGE vt_page = new;
      page.enable_action("Addr Map", FALSE);
      page.enable_action("Sets", FALSE);
      page.enable_action("Reg-Files", FALSE);
      page.enable_action("Seq", FALSE);
      page.set_title("RAM");
      page.set_html_body(detail_report);
      page.show();
   };
};

extend vr_ad_mem_obj {
     stripe(s : vt_stripe,is_packing_high : bool)  is {
      var db_lnk :=  global.vr_ad_manager.lnk_instance(me,me.to_string());
      var offset_str := append(hex(offset));
      s.add_box(db_lnk, offset_str, LIGHT_PURPLE);
      s.vr_ad_add_field_boxes_low(me,"*",TRUE,CYAN);
   }; 
   
   stripex() : list of vr_ad_stripe is {
      var db_lnk :=  global.vr_ad_manager.lnk_instance(me,me.to_string());
      var offset_str := append(hex(offset));
      var s := new vt_stripe;
      s.add_box(db_lnk, offset_str, LIGHT_PURPLE);
      result = global.vr_ad_manager.add_field_box(s,me,CYAN,0,FALSE);
   }; 
     
   visualize() is also {
      var mem_stripes : list of string;
      mem_stripes.add(append("<center><h2>Stripes for ",
       global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
      
      mem_stripes.add(global.vr_ad_manager.html_stripe(stripex()));
      // var html_file := vt.list_to_html(reg_stripes);
      var page : VR_AD_PAGE vt_page = new;
      page.enable_action("Addr Map", FALSE);
      page.enable_action("Sets", FALSE);
      page.enable_action("Reg-Files", FALSE);
      page.enable_action("Seq", FALSE);
      page.set_title("Register - Stripe");
      page.set_html_body(mem_stripes);
      page.show();
   };
};

};

'>
