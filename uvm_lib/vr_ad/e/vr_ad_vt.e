## UVC MSI mode checksum: 901850545
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_vt.e
 
Title       : Register model - Visualization

Created     : 2003

Description : This file contains visulization for Memory and Registers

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

import vr_ad_vt_page_slice_patch;
    
define VR_AD_VT_TABLE vt_table;


extend vr_ad_manager {
    private m_count: int;
        
    private get_new_name(): string is {
        m_count += 1;
        result = dec("_vr_ad_", m_count);
    };
        
    package create_vt_table(cols: list of vt_table_col): VR_AD_VT_TABLE is {
        
        result = vt.element_factory.create_table(get_new_name(), cols);
       
    };
};

extend vr_ad_manager {
   lnk_instance(s : any_struct, str : string) : string is {
      result = vt.lnk_command(append("show data ",
       vt.instance_to_string(s)),str);
   };
};

extend vt_color : [VR_AD_TABLE_BG = 0xFFFFCD];
extend REG vr_ad_operation {
   get_stripe_body(s : vt_stripe) is only {
      var mreg := get_reg();
      var lnk := global.vr_ad_manager.lnk_instance(mreg,mreg.kind.as_a(string));
      s.add_box(lnk,direction,LIGHT_BLUE);
      if not backdoor {
         s.add_box("Address",address,LIGHT_BLUE);
      } else {
         s.add_box("Backdoor",address,LIGHT_BLUE);
      };
      s.add_divider();
      s.vr_ad_add_field_boxes_high(mreg,"*",TRUE,LIGHT_BLUE);
   };
};

extend INDIRECT'mode vr_ad_sequence {
   get_stripe_body(s : vt_stripe) is only {
      if reg != NULL {
         var lnk := global.vr_ad_manager.lnk_instance(reg,reg.kind.as_a(string));
         s.add_box(lnk,direction,LIGHT_BLUE);
         s.add_divider();
         s.vr_ad_add_field_boxes_high(reg,"*",TRUE,LIGHT_BLUE);
      };
   };
};

extend vr_ad_base {
   visualize() is {};
   detailed() is {};
};

extend vt_window_kind: [VR_AD_MAP];
extend VR_AD_MAP vt_window {
    me2vt() : string is {
      return vt.instance_to_string(me);
   };
   configure() is also {
      
      set_title_prefix("Addr Map");
      
      set_size(650, 650);
      set_location(400, 30);
      
      // addr map
      add_menu_item("AD Utility", "Addr Map", 
       "Show address map", 
       append(me2vt(),".as_a(VR_AD_MAP vt_window).visualize()"),
       "vr_ad/e/AddressMap.gif", "Ad-Map");
      // sets
      add_menu_item("AD Utility", "Sets", 
       "Show sets", 
       append(me2vt(),".as_a(VR_AD_MAP vt_window).visualize_sets()"),
       "vr_ad/e/AddressSets.gif", "Sets");
       // register files
      add_menu_item("AD Utility", "Reg-Files", 
        "Show all register files", 
       append(me2vt(),".as_a(VR_AD_MAP vt_window).visualize_reg_files()"),
       "vr_ad/e/RegisterFiles.gif", "Reg-Files");
      add_toolbar_separator();
      add_menu_item("AD Utility", "Seq", 
        "Show all register SD", 
       append(me2vt(),".as_a(VR_AD_MAP vt_window).visualize_rsd()"),
       "vr_ad/e/StripCharts.gif", "Seq"); 
      
   };
   
   visualize_sets() is {
      get_current_page().as_a(VR_AD_PAGE vt_page).map.visualize_sets();
   }; 
   visualize_reg_files() is {
      get_current_page().as_a(VR_AD_PAGE vt_page).map.visualize_reg_files();
   };
   visualize_rsd() is {
      get_current_page().as_a(VR_AD_PAGE vt_page).map.visualize_rsd();
   };
   visualize() is {
      get_current_page().as_a(VR_AD_PAGE vt_page).map.visualize();
   };
};

extend vr_ad_group {
   
   visualize() is also {
      var detail_report : list of string; 
      var cols : list of vt_table_col;
      var col : vt_table_col;
      var cell_hight : uint;
     
      col = new vt_table_col;
      col.set_title("Addr");
      cols.add(col);
      col = new vt_table_col;
      col.set_title("Item");
      cols.add(col);
       
      var detail_table := global.vr_ad_manager.create_vt_table(cols);       
      detail_table.set_width(40,TRUE);
      
      var region_start : int(bits:*);
      var region_size  : int(bits:*);
      var node_index   : uint;
      var the_item     : string;
      var table_entry_index : uint;
      
      while region_start < get_size() {
         if (ad_nodes.size() > node_index) and (region_start == ad_nodes[node_index].offset) {
            region_size = ad_nodes[node_index].offset_end - ad_nodes[node_index].offset + 1;
            the_item = vt.lnk_command(
             append(vt.instance_to_string(ad_nodes[node_index].ad_item),
              ".visualize()"),
             append(ad_nodes[node_index].ad_item.get_kind_string(),"-",
             str_split(vt.instance_to_string(ad_nodes[node_index].ad_item),"-").top()));
            node_index += 1;
         } else {
            region_size = ad_nodes.size() > node_index ?
            ad_nodes[node_index].offset  - region_start : get_size() - region_start;
            the_item = "UNUSED";
         };
         
         var cells: list of string; 
         case region_size {
            [0..256K]   : {cell_hight = 0};
            [256K..1M]  : {cell_hight = 1};
            [1M..256M]  : {cell_hight = 2};
            default     : {cell_hight = 3};
         };
         if me is a vr_ad_map {
            cells.add(appendf("%08x - %08x",region_start,region_start - 1 + region_size));
         } else {
            cells.add(appendf("%08x",region_start));
         };
         cells.add(append(str_repeat(vt.HTML_NEWLINE, cell_hight), the_item,
          str_repeat(vt.HTML_NEWLINE, cell_hight)));
         var row:= detail_table.add_row(cells);
         row.set_cell_bg(1,the_item == "UNUSED" ? LIGHT_GRAY : LIGHT_GREEN);
         
         table_entry_index += 1;
         region_start += region_size;
         
      };
      detail_report.add(append("<center><h2>Address Map - ",
       global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
      detail_report.add(vt.html_table(detail_table));
      var page : VR_AD_PAGE vt_page = new;
      if me is a vr_ad_map (map) {
         page.map = map;
         page.set_title("Top-Level");
      } else {
         page.enable_action("Addr Map", FALSE);
         page.enable_action("Sets", FALSE);
         page.enable_action("Reg-Files", FALSE);
         page.enable_action("Seq", FALSE);
         page.set_title("Register file - Visualization");
      }; // ! if me is a vr...
      page.set_html_body(detail_report);
      page.show();
   };
};

extend vt_page_kind: [VR_AD_PAGE];
extend VR_AD_PAGE vt_page {
   !map : vr_ad_map;
   configure() is also {
      set_window_kind(VR_AD_MAP);
   };
};
extend vr_ad_map {
   
   // wrap the dialog message
    display_dialog(msg : string) is {
       if (display.on) {
          display.show_info_dialog(msg);
       };
    };

   create_map_col() : list of vt_table_col is {
        
      // Area
      var col : vt_table_col; 
      col = new vt_table_col;
      col.set_title("Index");
      col.set_tooltip("Index");
      col.set_col_kind(NUMBER);
      //col.set_col_width(5); 
      result.add(col);
      
      col = new vt_table_col;
      col.set_title("Address");
      col.set_tooltip("Address");
      // col.set_col_kind(NUMBER);
      //col.set_col_width(10); 
      result.add(col);
      
      col = new vt_table_col;
      col.set_title("Item");
      col.set_tooltip("Item");
      //col.set_col_width(30); 
      result.add(col);
      
      col = new vt_table_col;
      col.set_title("Value");
      col.set_tooltip("Value");
      col.set_sortable(FALSE);
      //col.set_col_width(15); 
      result.add(col);
      
      col = new vt_table_col;
      col.set_title("Stripe Chart");
      col.set_tooltip("Stripe Chart"); 
      col.set_sortable(FALSE);
      //col.set_col_width(15); 
      result.add(col);
   };
    me2vt() : string is {
      return vt.instance_to_string(me);
   };
   vt_map_control() : list of string is {
   };
   
   visualize_reg_files() is {
      var file_report : list of string;
        // Area
      var col : vt_table_col;
      var cols : list of vt_table_col;
      col = new vt_table_col;
      col.set_title("Index");
      col.set_tooltip("Index");
      col.set_col_kind(NUMBER);
      //col.set_col_width(5); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Address");
      col.set_tooltip("Address");
      // col.set_col_kind(NUMBER);
      //col.set_col_width(10); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Item");
      col.set_tooltip("Item");
      //col.set_col_width(30); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Stripe Chart");
      col.set_tooltip("Stripe Chart"); 
      col.set_sortable(FALSE);
      //col.set_col_width(15); 
      cols.add(col);
      var map_table := global.vr_ad_manager.create_vt_table(cols);

      map_table.set_width(75,TRUE); 
      map_table.set_title_row_bg(VR_AD_TABLE_BG);
      for each (f) in get_all_reg_files() {
         var cells: list of string;   
         
         cells.add(dec(index+1));
         // currntly there is no offest because of indirect reg-files
         var f_offsets : string;
         var f_addrs :=  get_address_by_instance(f);
         if f_addrs is empty {
            f_offsets = "Unmapped"
         } else {
            for each (ad) in f_addrs {
               f_offsets = append(f_offsets,index != 0 ? ", " : "",hex(ad)," - ",hex(ad+f.size-1));
            };
         };
         cells.add(f_offsets);
         // cells.add(n.offset.as_a(string)," - ",(n.offset+n.size-1).as_a(string)));
         // item link
         cells.add(global.vr_ad_manager.lnk_instance(f,f.to_string()));
         // value
        
         --cells.add(vt.btn_command(append(vt.instance_to_string(f),
         --  ".detailed()"),"Detail"));
         
         // stripes
         cells.add(vt.btn_command(append(vt.instance_to_string(f),
          ".visualize()"),"Show"));
         
         var row:= map_table.add_row(cells);
      };
      file_report.add(append("<center><h2>Register Files of ",
        global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
      file_report.add(vt.html_table(map_table));
      
      // Show the page
      var page : VR_AD_PAGE vt_page = new;
      page.map = me;
      page.set_title("Register Files");
      page.set_html_body(file_report);
      page.show();
      
   };
   visualize_sets() is {
      var sets_report : list of string;
      var cols : list of vt_table_col;
      var col : vt_table_col; 
      col = new vt_table_col;
      col.set_title("Name");
      col.set_tooltip("Set Name");
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Content");
      col.set_tooltip("Set Content");
      col.set_sortable(FALSE);
      cols.add(col);
       
      var set_table := global.vr_ad_manager.create_vt_table(cols); 
      
      set_table.set_width(75,TRUE); 
      set_table.set_title_row_bg(VR_AD_TABLE_BG);
      var all_sets := get_all_sets();
      var all_sets_names := get_all_sets_names();
      // filter the list
      var fidx : uint = 
        all_sets_names.first_index(it == "occupied_addrs_start");
      if fidx != UNDEF {
         all_sets.fast_delete(fidx);
         all_sets_names.fast_delete(fidx);
      };
      
      for i from 0 to all_sets.size() - 1 {
         var cells : list of string;
         
         cells.add(all_sets_names[i]);
         cells.add(all_sets[i].to_string());
         
         compute set_table.add_row(cells);
      };
      sets_report.add(append("<center><h2>Address Sets of ",
       global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
      sets_report.add(vt.html_table(set_table));
      // Show the page
      var page : VR_AD_PAGE vt_page = new;
      page.map = me;
      page.set_title("Sets");
      page.set_html_body(sets_report);
      page.show();
   };
   
   visualize_rsd() is {
      #ifdef SPECMAN_VERSION_13_10_OR_LATER {
      warning("Sequence stripe charts are no longer supported in the vr_ad gui, use the command \"trace seq -trans\" and the simvision sequences gui.");
      display_dialog("STRIPE WARNING");    
      } else {
      var rsd : vr_ad_sequence_driver;
      rsd = get_all_units(vr_ad_sequence_driver).first(.addr_map == me);
      if rsd == NULL { out("This map does not have a corresponding RSD. There are no sequences to show !");return };
      var stripe_viewer : sn_stripe_viewer;
      stripe_viewer = new sn_stripe_viewer with {
          .num_of_items = 20;        
          --.start        = 0;
          .cur_idx      = 0;
          .indent_mode  =  DEPTH;
          .use_choose_seq_option = FALSE;
          .use_stream_prefix     = FALSE;
          .stripe_mode           = DRIVERS;
      };
      if rsd.get_trace_list().is_empty() {
         warning("No stripe charts were collected, use the command \"trace seq log_only\"");
         display_dialog("STRIPE WARNING");
         return;
      };
      stripe_viewer.names.add(rsd.e_path());
      stripe_viewer.stripe_list.add(rsd.get_trace_list()); 
      stripe_viewer.show_stripe();
      };
          
   };
    
   detailed() is also {
      var map_report : list of string;
      var no_rmask   : vr_ad_node_static_info;
      
      // For Write only registers, we want to show their real values.
      // Therefor we use special static_info.
      no_rmask = new vr_ad_node_static_info with {
         .rmask = ~0;
      };
      
      var cols:= create_map_col();
      var map_table := global.vr_ad_manager.create_vt_table(cols);
      map_table.set_width(100,TRUE);
      map_table.set_title_row_bg(VR_AD_TABLE_BG);
      for each (n) in get_all_nodes() {
         var cells: list of string;   
         
         cells.add(dec(index+1));
         if n.offset_end - n.offset == 0 { // no range in offset
            cells.add(append(str_repeat("&nbsp;", n.depth*3),hex(n.offset)));
         } else { // offset with range
            cells.add(append(str_repeat("&nbsp;", n.depth*3),hex(n.offset),
             " - ",hex(n.offset+n.size-1)));
         };
         // item link
         cells.add(append(str_repeat("&nbsp;", n.depth*3),
          global.vr_ad_manager.lnk_instance(n.ad_item,n.ad_item.to_string())));
         // values in a list of bytes
         if n.ad_item is a vr_ad_reg {
            cells.add(hex(n.ad_item.fetch_body(0,n.ad_item.get_size(),NULL,
             FALSE,FALSE,no_rmask)));
         } else {
             // No Detailed, it caused inconsistency in the VT
            -- cells.add(vt.btn_command(append(vt.instance_to_string(n.ad_item),
            --  ".detailed()"),"Detail"));
            cells.add("");
         };
         // stripes
         cells.add(vt.btn_command(append(vt.instance_to_string(n.ad_item),
          ".visualize()"),"Show"));
         var row:= map_table.add_row(cells);
      };
      map_report.add(append("<center><h2>Address Map of ",
      				 global.vr_ad_manager.lnk_instance(
      				 me,me.to_string()),"</h2></center>"));
      map_report.add(vt_map_control());
      map_report.add(vt.html_table(map_table));
      // Show the page
      var page : VR_AD_PAGE vt_page = new;
      page.map = me;
      page.set_title("Detailed");
      page.set_html_body(map_report);
      page.show();
   };
   
//    detailed() is {
//       var detail_report : list of string;
//       var detail_table := new VR_AD_VT_TABLE;
//       detail_table.set_title_row_bg(VR_AD_TABLE_BG);
//       detail_table.set_columns(create_detail_col());
//       detail_table.set_width(100,TRUE);
//       var data :=  fetch_body(0,get_size(),me,FALSE,FALSE);
//       var idx : uint;
//       while idx < data.size()  {
//          var cells: list of string; 
//          cells.add(hex(idx));
//          cells.add(hex(data[idx..(idx+3 > data.size()-1 ? data.size()-1 : idx +3)].reverse()));
//          idx += 4;
//          var row:= detail_table.add_row(cells);
//       };
//       detail_report.add(append("<center><h2>Address Map - Detailed info of ",
//        global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
//       detail_report.add(vt.html_table(detail_table));
      
//       // Show the page
//       var page : VR_AD_PAGE vt_page = new;
//       page.map = me;
//       page.set_title("Address Map - Detailed");
//       page.set_html_body(detail_report);
//       page.show();
//    };
};

extend vr_ad_reg_base {
   
   stripe(s : vt_stripe,is_packing_high : bool)  is {
      var db_lnk := global.vr_ad_manager.lnk_instance(me,"Register");
      var kind_desc :=  vt.lnk_command(append("var Description := ",
       vt.instance_to_string(me),".get_description();print Description using window"),
       short_name());
      s.add_box(db_lnk, kind_desc, LIGHT_PURPLE);
      s.add_box("Value",hex(read_reg_rawval()),LIGHT_PURPLE);
      if is_packing_high {
         s.vr_ad_add_field_boxes_high(me,"*",TRUE,CYAN);
      } else {
         s.vr_ad_add_field_boxes_low(me,"*",TRUE,CYAN);
      };
   };
   visualize() is also {
      var reg_stripes : list of string;
      reg_stripes.add(append("<center><h2>Register - Stripes for ",
       global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
      var s := new vt_stripe;
      var is_packing_high : bool = get_packing_option() == packing.high;
      stripe(s,is_packing_high);
      reg_stripes.add(vt.html_stripe(s,0));
      var page : VR_AD_PAGE vt_page = new;
      page.enable_action("Addr Map", FALSE);
      page.enable_action("Sets", FALSE);
      page.enable_action("Reg-Files", FALSE);
      page.enable_action("Seq", FALSE);
      page.set_title("Register - Stripe");
      page.set_html_body(reg_stripes);
      page.show();
   };
};

extend vr_ad_reg_file {
   
   visualize() is also {
      var body_slices : list of vt_page_body_slice;
      var cur_slice : vt_page_body_slice;
      var s : vt_stripe;
      
      for each (n) in get_all_nodes() {
         if index % 100 == 0 {
            cur_slice = new vt_page_body_slice;
            cur_slice.body.add(append("<center><h2>Register File  - Stripes for ",
             global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
            body_slices.add(cur_slice);
         };
         s = new vt_stripe;
         s.add_box("Offset",n.offset,YELLOW);
         s.add_divider();
         if n.ad_item is a vr_ad_reg_base (r) {  
            r.stripe(s,packing_mode == packing.high);
            cur_slice.body.add(vt.html_stripe(s,0));
         } else if n.ad_item is a vr_ad_reg_file (f) {
            s.add_box("Register File",kind,LIGHT_PURPLE);
            cur_slice.body.add(vt.html_stripe(s,0));
         };
      };
      // Show the page
      var page : VR_AD_PAGE vt_page = new;
      page.enable_action("Addr Map", FALSE);
      page.enable_action("Sets", FALSE);
      page.enable_action("Reg-Files", FALSE);
      page.enable_action("Seq", FALSE);
      page.set_title("Register File - Stripes");
      
      if body_slices is empty {
         cur_slice = new vt_page_body_slice;
         cur_slice.body.add(append("<center><h2>Register File  - Stripes for ",
          global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
         body_slices.add(cur_slice);
      };
      page.set_html_body_slices(body_slices);
      page.show();
   };
   
//    detailed() is {
//       var detail_report : list of string;
//       var detail_table := new VR_AD_VT_TABLE;
//       detail_table.set_title_row_bg(VR_AD_TABLE_BG);
//       detail_table.set_columns(create_detail_col());
//       detail_table.set_width(100,TRUE);
//       var data :=  fetch_body(0,get_size(),me,FALSE,FALSE);
//       var idx : uint;
//       while idx < data.size()  {
//          var cells: list of string; 
//          cells.add(hex(idx));
//          // print data;
//          // print data[idx..(idx+3 > data.size()-1 ? data.size()-1 : idx +3)];
//          cells.add(hex(data[idx..(idx+3 > data.size()-1 ? data.size()-1 : idx +3)].reverse()));
//          idx += 4;
//          var row:= detail_table.add_row(cells);
//       };
      
//       detail_report.add(append("<center><h2>Register File - Detailed info of ",
//        global.vr_ad_manager.lnk_instance(me,me.to_string()),"</h2></center>"));
//       detail_report.add(vt.html_table(detail_table));
      
//       // Show the page
//       var page : VR_AD_PAGE vt_page = new;
//       page.enable_action("Addr Map", FALSE);
//       page.enable_action("Sets", FALSE);
//       page.enable_action("Reg-Files", FALSE);
//       page.enable_action("Seq", FALSE);
//       page.set_title("Register File - Detailed");
//       page.set_html_body(detail_report);
//       page.show();
//    };
};

extend vt_window_kind: [VR_AD_MAPS];
extend VR_AD_MAPS vt_window {
    configure() is also {
      
      set_title_prefix("Addr Maps");
      
      set_size(650, 650);
      set_location(390, 20);
   };
};

struct vr_ad_stripe {
   stripe     : vt_stripe;
   indent     : uint;
   get_stripe() : vt_stripe is {
      return stripe; 
   };
   get_indent() : uint is {
      return indent;
   };
};

extend vr_ad_manager {
   visualize_maps() is {
      var maps := each vr_ad_map starting from sys;
      var maps_report : list of string;
      var cols : list of vt_table_col;
      var col : vt_table_col; 
      col = new vt_table_col;
      col.set_title("Index");
      col.set_tooltip("Index");
      col.set_col_kind(NUMBER);
      col.set_col_width(3); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Map");
      col.set_tooltip("Address Map");
      col.set_col_width(20); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Top-Level");
      col.set_sortable(FALSE);
      col.set_col_width(10); 
      cols.add(col);
      
      col = new vt_table_col;
      col.set_title("Detailed");
      col.set_sortable(FALSE);
      col.set_col_width(10); 
      cols.add(col);
      
      var maps_table :=  global.vr_ad_manager.create_vt_table(cols);
       
      maps_table.set_width(100,TRUE);
      maps_table.set_title_row_bg(VR_AD_TABLE_BG);
     
      for each (m) in maps.reverse() {
         var cells: list of string; 
         var map_name : string = 
           global.vr_ad_manager.get_field_name(m.get_unit(),m,"vr_ad_map");
         if map_name == "" {
            map_name = m.to_string();
         };
         cells.add(dec(index+1));
         cells.add( append(m.get_unit().e_path(),
          ":\n", global.vr_ad_manager.lnk_instance(m,map_name)));
         cells.add(vt.btn_command(append(vt.instance_to_string(m),
          ".visualize()"),"Show"));
         cells.add(vt.btn_command(append(vt.instance_to_string(m),
          ".detailed()"),"Show"));
          var row:= maps_table.add_row(cells);
      };
      
      maps_report.add("<center><h2>All Address Maps</h2></center> ");
      maps_report.add(vt.html_table(maps_table));
      // Show the page
      var page : VR_AD_PAGE vt_page = new;
      page.enable_action("Addr Map", FALSE);
      page.enable_action("Sets", FALSE);
      page.enable_action("Reg-Files", FALSE);
      page.enable_action("Seq", FALSE);
      page.set_title("All Address Maps");
      page.set_html_body(maps_report);
      page.show();
   };
   
   create_detail_col() : list of vt_table_col is {  
       // Area
       var col : vt_table_col; 
       col = new vt_table_col;
       col.set_title("Offset");
       col.set_tooltip("Offset");
       col.set_col_kind(NUMBER);
       col.set_col_width(5); 
       result.add(col);
       
       col = new vt_table_col;
       col.set_title("Content");
       col.set_tooltip("Content");
       // col.set_col_kind(NUMBER);
       col.set_sortable(FALSE);
       col.set_col_width(25); 
       result.add(col);
    };
   
   html_stripe(ad_stripes : list of vr_ad_stripe) : list of string is {
      for each (ads) in ad_stripes {
         result.add(vt.html_stripe(ads.stripe, ads.indent));
      };
   };
   
   new_ad_stripe(stripe : vt_stripe, indent : uint) : vr_ad_stripe is {
      result = new;
      result.stripe = stripe;
      result.indent = indent;
   };
   
   add_field_box(stripe : vt_stripe, the_struct: any_struct, color: vt_color, 
    indent : uint, use_packing_high : bool) : list of vr_ad_stripe is {
      
      -- Preliminary stuff
      if the_struct == NULL then {
         return {};
      };
      
      var names     : list of string;
      var reg_bits  : list of string;
      var values    : list of string;
      var next_bit  : uint;
      var s         : rf_struct = rf_manager.get_exact_subtype_of_instance(the_struct);
      var cvalue    : string;
      result.add(new_ad_stripe(stripe,indent));
      
      var all_fields := s.get_fields();
      if use_packing_high {
         all_fields = all_fields.reverse()
      };
      for each (f) in all_fields {
         if f.is_physical() {
            
            // Compute size in bits of the field
            var field_packed_size : uint = 
              global.vr_ad_manager.get_size_of_field(the_struct,f,0);
            var f_type := f.get_type();
            
            // Add to lists
            names.add(f.get_name());
            
            if f_type is a rf_numeric {
               var cs:= get_config(print,radix); 
               set_config(print, radix, hex);
               cvalue = 
               f_type.value_to_string(f.get_value(the_struct).get_value());
               set_config(print, radix, cs);
            }  else if f_type is a rf_enum {
               cvalue = 
               f_type.value_to_string(f.get_value(the_struct).get_value());
               var val: int = f.get_value(the_struct).get_value().unsafe();
               cvalue = 
               append(cvalue," (",dec(val),")");
            }  else if f_type is a rf_bool {
               cvalue = 
               f_type.value_to_string(f.get_value(the_struct).get_value());
            } else if f_type is a rf_struct (rfs) {
               var s_fld : any_struct = f.get_value(the_struct).get_value().unsafe();
               cvalue = append(s_fld.to_string());
               -- vt.lnk_command(append("%window.go_to_anchor(\"",f_name,"_",i,"\", TRUE,\"\")"),
               --  f.get_name()));
               var ns : vt_stripe = new;
               var idx_lnk := global.vr_ad_manager.lnk_instance(s_fld,s_fld.to_string());
               -- var anc := vt.html_anchor(f.get_name(),f.get_name());
               ns.add_box(idx_lnk, f.get_name(), LIGHT_BLUE);
               result.add(global.vr_ad_manager.add_field_box(ns,s_fld,CYAN,indent+1,use_packing_high));
               
            } else if f_type is a rf_list (rfl) {
               var vh := f.get_value(the_struct);
               // gte the type of the list
               var l_type : rf_type = rfl.get_element_type();
               var list_len : int;
                list_len = rf_manager.get_list_size(vh);
              
               cvalue = append(f.get_name(), "[",list_len,"]");
               // List elements are structs
               if l_type is a rf_struct {
                  var f_name : string = f.get_name();
                  for i from 0 to list_len - 1 {
                     var s_fld : any_struct = 
                     rf_manager.get_list_element(vh,i).get_value().unsafe();
                     -- cvalue = append(cvalue,",",
                     --  vt.lnk_command(append("%window.go_to_anchor(\"",f_name,"_",i,"\", TRUE,\"\")"),
                     --  i.as_a(string)));
                     var ns : vt_stripe = new;
                     var idx_lnk := global.vr_ad_manager.lnk_instance(s_fld,s_fld.to_string());
                     var l_name := append(f_name,"[",i,"]");
                     ns.add_box(idx_lnk, l_name, LIGHT_BLUE);
                     result.add(global.vr_ad_manager.add_field_box(ns,s_fld,CYAN,indent+1,use_packing_high));
                  };
               };
            };
            values.add(cvalue);
            reg_bits.add(append(dec(next_bit + field_packed_size - 1),":",dec(next_bit)));
            
            next_bit += field_packed_size;
         };
      };
         
      -- Finally, do the boxes
      var num_of_field : uint =  values.size();
      for each (v) in values.reverse() do {
         stripe.internal_add_box(append(names[num_of_field - 1 - index], " [" , 
          reg_bits[num_of_field -1 - index], "]"), v, color);
      };
   };
};

// Add the "Show Maps" into the Menubar 
display user menu "Show Maps" "show map -win";

--------------------------------------------------
-- Fix add_field_boxes of vt_stripe:
--------------------------------------------------
extend vt_stripe {
   vr_ad_add_field_boxes_high(the_struct: any_struct, fields_wildcard: string,physical_only: bool, color: vt_color) is {
      vr_ad_add_field_boxes(the_struct,fields_wildcard,physical_only,color,TRUE);
   };
   vr_ad_add_field_boxes_low(the_struct: any_struct, fields_wildcard: string,physical_only: bool, color: vt_color) is {
      vr_ad_add_field_boxes(the_struct,fields_wildcard,physical_only,color,FALSE);
   };
   vr_ad_add_field_boxes(the_struct: any_struct, 
   						 fields_wildcard: string,
   						 physical_only: bool, 
   						 color: vt_color, 
   						 use_packing_high : bool) is {
       
             
        -- Preliminary stuff
	if the_struct == NULL then {
	    return;
	};
	if not physical_only then {
	    error("vt.field_boxes() with non-physical fields is ",
		  "not implemented yet");
	};
      var names     : list of string;
      var reg_bits  : list of string;
      var values    : list of string;
      var next_bit  : uint;
      var s         : rf_struct = rf_manager.get_exact_subtype_of_instance(the_struct);
      var cvalue    : string;
     
      var all_fields := s.get_fields();
      if use_packing_high {
         all_fields = all_fields.reverse()
      };
      for each (f) in all_fields {
         if f.is_physical() {
            if f.get_name() !~ fields_wildcard then {
               continue;
            };
            
            // Compute size in bits of the field
            var field_packed_size : uint = 
              global.vr_ad_manager.get_size_of_field(the_struct,f,0);;
            
            // Add to lists
            names.add(f.get_name());
            if f.get_type() is a rf_numeric {
               var s:= get_config(print,radix); 
               set_config(print, radix, hex);
               cvalue = 
               f.get_type().value_to_string(f.get_value(the_struct).get_value());
               set_config(print, radix, s);
            } else if f.get_type() is a rf_enum { 
               cvalue = 
               f.get_type().value_to_string(f.get_value(the_struct).get_value());
               var val: int = f.get_value(the_struct).get_value().unsafe();
               cvalue = 
                 append(cvalue," (",dec(val),")");
            } else if f.get_type() is a rf_bool {
               cvalue = 
               f.get_type().value_to_string(f.get_value(the_struct).get_value());
            } else if f.get_type() is a rf_list (rfl) {
               cvalue = append("list of ",rfl.get_element_type().get_name());
            };
            values.add(cvalue);
            reg_bits.add(append(dec(next_bit + field_packed_size - 1),":",dec(next_bit)));
            
            next_bit += field_packed_size;
         };
      };
         
      -- Finally, do the boxes
      var num_of_field : uint =  values.size();
      for each (v) in values.reverse() do {
         internal_add_box(append(names[num_of_field - 1 - index], " [" , 
          reg_bits[num_of_field -1 - index], "]"), v, color);
      };
   };
};

};
   
'>
