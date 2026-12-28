## UVC MSI mode checksum: 659437386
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
package vr_sets;

#ifndef STANDARD_E {

extend vr_set {
    
    private !tmp_segments_list : list of vr_set_base_type_inf;

    //-------------------------------------------------------------------------
    clear() is {
       if root != NULL {
          root.unlink();
          global.qmm.release_inf(root);
          root = NULL;
       };
    };
     
    //-------------------------------------------------------------------------
     copy() : vr_set is only {
         result = new;
         if (root != NULL) {
             result.root = root.copy_recursively(NULL);
             result.root.you_are_root(vr_set_base_type_inf_MIN,vr_set_base_type_inf_MAX);
         }; // if (root != NUL...
         result.vr_set_base_type_inf_MIN = vr_set_base_type_inf_MIN;
         result.vr_set_base_type_inf_MAX = vr_set_base_type_inf_MAX;
     }; // copy() : vr_set ...


     //------------------------------------------------------------------------
     set_span(width : uint, signed : bool) is {
         if (signed) {
             vr_set_base_type_inf_MIN = -(1<<(width-1));
             vr_set_base_type_inf_MAX = (1<<(width-1))-1;
         }
           else {
             vr_set_base_type_inf_MIN = 0;
             vr_set_base_type_inf_MAX = (1<<width)-1;
         }; // ! if (signed) 
     }; // set_span(width ...
    //-------------------------------------------------------------------------
    // Complexity: O(log(|me|)*|s|)
    union(s : vr_set) is {
        tmp_segments_list.clear();
        if (s.root != NULL) {s.root.inorder(tmp_segments_list)};
        for i from 0 to tmp_segments_list.size()-2 step 2 {
            me.add_segment(tmp_segments_list[i],tmp_segments_list[i+1]);
        };
        tmp_segments_list.clear();
    };

    //-------------------------------------------------------------------------
    // Complexity: O(log(|me|)*|s|)
    intersect(s : vr_set) is {
        tmp_segments_list.clear();
        if (s.root == NULL) {
           clear();
           return;
        };
       
       s.root.inorder(tmp_segments_list);
        
        var last_ind := tmp_segments_list.size()-1;
        for i from 0 to last_ind {
            if (i == 0) {
                var x := tmp_segments_list[i];
                if (vr_set_base_type_inf_MIN < x) {
                    me.remove_segment(vr_set_base_type_inf_MIN,x-1);
                };
            }
            else if (i == last_ind) {
                var x := tmp_segments_list[i];
                if (x < vr_set_base_type_inf_MAX) {
                    me.remove_segment(x+1,vr_set_base_type_inf_MAX);
                };
            }
            else if ((i%2)==0) { -- i = 2,4,6,...
                me.remove_segment(
                    tmp_segments_list[i-1]+1,tmp_segments_list[i]-1);
            };
        };
        tmp_segments_list.clear();        
    };

    //-------------------------------------------------------------------------
    // Complexity: O(log(|me|)*|s|)
    subtract(s : vr_set) is {
        tmp_segments_list.clear();
        if (s.root != NULL) {s.root.inorder(tmp_segments_list)};
        for i from 0 to tmp_segments_list.size()-2 step 2 {
            me.remove_segment(tmp_segments_list[i],tmp_segments_list[i+1]);
        };
        tmp_segments_list.clear();        
    };

    //-------------------------------------------------------------------------
    // Complexity: O(|me|)
    complement() is {
        tmp_segments_list.clear();
        if (root != NULL) {
            root.inorder(tmp_segments_list);
            
            
            me.clear();
            me.add_segment(vr_set_base_type_inf_MIN,vr_set_base_type_inf_MAX);
            for i from 0 to tmp_segments_list.size()-2 step 2 {
                me.remove_segment(tmp_segments_list[i],tmp_segments_list[i+1]);
            };
        }
        else {
            me.add_segment(vr_set_base_type_inf_MIN,vr_set_base_type_inf_MAX);
        };
    };

    //-------------------------------------------------------------------------
     is_in_set(x : vr_set_base_type_inf) : bool is {
         if (root != NULL) {
             root.get_relevant_for_boundaries(x,x,interfering);
             result = !interfering.is_empty();
             interfering.clear();
         };

     }; // is_in_set(x : base...

    //-------------------------------------------------------------------------
    closest_from_above(x : vr_set_base_type_inf) : vr_set_base_type_inf is {
        result = x;
        if (root != NULL) {
            root.get_relevant_for_boundaries(x,vr_set_base_type_inf_MAX,interfering);
        };
        if (!interfering.is_empty()) {
            result = interfering[0].lower_segment().get_lb();
            interfering.clear();
        };
    };
    //-------------------------------------------------------------------------
    closest_from_below(x : vr_set_base_type_inf) : vr_set_base_type_inf is {
        result = x;
        if (root != NULL) {
            root.get_relevant_for_boundaries(vr_set_base_type_inf_MIN,x,interfering);
        };
        if (!interfering.is_empty()) {
            result = interfering.pop().upper_segment().get_lb();
            interfering.clear();
        };
    };
    
    //-------------------------------------------------------------------------
    segment_split()   : list of vr_any_set  is {
        if (root != NULL) {
            root.inorder(tmp_segments_list);
            var last_ind := tmp_segments_list.size()-2;
            for i from 0 to last_ind step 2 {
                var new_set : vr_set = unsafe_new;
                new_set.init();
                new_set.add_segment(
                    tmp_segments_list[i],
                    tmp_segments_list[i+1]);
                result.add(new_set);
            };
            tmp_segments_list.clear();
        };
    };

    //-------------------------------------------------------------------------
    to_list() : list of vr_set_base_type_inf is {
        if (root != NULL) {
            root.inorder(tmp_segments_list);
            var last_ind := tmp_segments_list.size()-2;
            for i from 0 to last_ind step 2 {
                var l := tmp_segments_list[i];
                var r := tmp_segments_list[i+1];
                for j from l to r {
                    result.add(j);
                };
            };
            tmp_segments_list.clear();
        };

    };
    
    //-------------------------------------------------------------------------
    to_segment_list() : list of vr_set_base_type_inf is {
        if (root != NULL) {
            root.inorder(result);
        };
    };

    
};

};
    
'>
