~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_iterator.e

Title       : Register Iterator

Created     : 2003

Description : Implementing a register iterator for register files and 
              address maps.

Notes       :
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Copyright (c) 2003 Cadence Design Systems,Inc.All rights reserved worldwide
(Acquired from Verisity Design,Inc.,2005).
Please refer to the terms and conditions in $IPCM_HOME

~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
<'
// Register Iterator
struct vr_ad_reg_iterator {
    // Start iterating from address
    go_addr(addr : vr_ad_addr_t) is undefined;
    // Go next register 
    go_next() is undefined;
    // Get address of current element
    get_addr() : vr_ad_addr_t is undefined;
    // Get register
    get_reg() : vr_ad_reg is undefined;
    // Get register size in bytes
    get_reg_size() : uint is undefined;
    // Get address_width_in_bytes of the current register file
    get_width() : uint is undefined;
};

extend vr_ad_group {
   // Create an iterator for a register file or an address map
   get_reg_iterator() : vr_ad_reg_iterator is undefined;
};


//------------------------------------------------------------
// Iterator Implementation
//------------------------------------------------------------

// Reg Iterator - Implementation
extend vr_ad_reg_iterator {
   !cur_idx        : int;
   !idx_list       : list of uint;
   !top_ad         : vr_ad_group;
   !cur_ad         : vr_ad_group;
   !ad_list        : list of vr_ad_group;
   !node_list      : list of vr_ad_node;
   !cur_node       : vr_ad_node;
   go_addr(addr : vr_ad_addr_t) is {
      cur_idx   = -1;
      cur_ad    = top_ad;
      cur_node  = NULL;
      ad_list.clear();
      node_list.clear();
      idx_list.clear();
      repeat {
         go_next();
      } until get_reg() == NULL or get_addr() + get_reg_size() > addr;
   };
   
   
   
   // Go next item
   go_next() is {
      cur_idx += 1;
      if cur_idx < cur_ad.ad_nodes.size() {
         // 
      } else {
         if not ad_list.is_empty() {
            cur_ad = ad_list.pop();
            cur_idx = idx_list.pop();
            cur_node = node_list.pop();
            cur_idx += 1;
         };
      };
      
      repeat {
         cur_node = get_node();
         if cur_node != NULL {
            if cur_node.ad_item is a vr_ad_group (g) {
               idx_list.push(cur_idx);
               ad_list.push(cur_ad);
               node_list.push(cur_node);
               cur_ad = g;
               cur_idx = 0;
            };
         };
      } until cur_node == NULL or cur_node.ad_item is a vr_ad_reg;
   };
   
   // Get register address
   get_addr() : vr_ad_addr_t is {
      if cur_node != NULL {
         for each (node) in node_list {
            result += node.offset;
         };
         result += cur_node.offset
      };
   };
   
   // Get register
   get_reg() : vr_ad_reg is {
      if cur_node != NULL {
         result = cur_node.ad_item.as_a(vr_ad_reg);
      };
   };
   
   // Get register size in bytes
   get_reg_size() : uint is {
      if cur_node != NULL {
         if cur_node.ad_item is a vr_ad_reg (r) {
            result = r.get_size();
         };
      };
   };
   
   // Get node
   get_node() : vr_ad_node is {
      if cur_idx < cur_ad.ad_nodes.size() {
         result = cur_ad.ad_nodes[cur_idx];
      };
   };
   
   // Get register file width
   get_width() : uint is {
      result = cur_ad.get_addr_width_in_bytes();
   };
};

extend vr_ad_group {
   get_reg_iterator() : vr_ad_reg_iterator is {
      result = new;
      result.top_ad = me;
   };
};


'>
