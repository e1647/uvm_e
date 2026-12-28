## UVC MSI mode checksum: 2298053980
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

    unlink_subtree(t : qt_node_inf) is {
        var void_top := t.void_top();
        void_top.unlink();
        if (void_top == root) {
            root = NULL;
        };
        global.qmm.release_inf(void_top);
    };

    //-------------------------------------------------------------------------
    to_string() : string is only {
        if (root != NULL) {
            result = append("{",root.set_to_string(),"}");
        }
        else {
            result = "{}";
        };
    };

    //-------------------------------------------------------------------------
    add_segment(min : vr_set_base_type_inf, max : vr_set_base_type_inf) is {
        
        -- if the tree exists find and exclude all adjacenmt segments
        -- compute new 'min' and 'max' using the excluded segments
        if (root != NULL) {
            
           var adj_min : vr_set_base_type_inf = 
           (min > vr_set_base_type_inf_MIN) ? min-1 : min;
           var adj_max : vr_set_base_type_inf = 
             (max < vr_set_base_type_inf_MAX) ? max+1 : max;
            root.get_relevant_for_boundaries(adj_min,adj_max,interfering);
            
            for each in interfering {
                var it_min := it.get_lb();
                var it_max := it.get_rb();
                
                if (it_min < min) { min = it_min; };
                if (it_max > max) { max = it_max; };
                
                unlink_subtree(it);

            };
            interfering.clear();
        };
        
        -- 'root' may become NULL as a result of the above code
        if (root == NULL) { -- root == NULL -- create the tree
            root = global.qmm.new_split_inf_node();
            root.you_are_root(vr_set_base_type_inf_MIN, vr_set_base_type_inf_MAX);
        }; 

        var new_segment := global.qmm.new_segment_inf_node();
        new_segment.set_lb(min); new_segment.set_rb(max);
        root.add_segment(new_segment);
    };
    

    
    //-------------------------------------------------------------------------
     protected remove_segment(min : vr_set_base_type_inf, max : vr_set_base_type_inf) is{
        
        assert (min <= max);
        
        if (root != NULL) {
            
            root.get_relevant_for_boundaries(min,max,interfering);
            
            for each in interfering {
                unlink_subtree(it);
            
                if (it.is_segment()) { -- 'split'-nodes are always fully in
                    var it_min := it.get_lb();
                    var it_max := it.get_rb();
                    if (it_min < min) { 
                        var new_segment := global.qmm.new_segment_inf_node();
                        new_segment.set_lb(it_min); new_segment.set_rb(min-1);
                        -- 'root' may become NULL as a result of 'unlink'
                        if (root == NULL) { -- root == NULL -- create the tree
                            root = global.qmm.new_split_inf_node();
                            root.you_are_root(vr_set_base_type_inf_MIN, 
                             vr_set_base_type_inf_MAX);
                        }; 
                        root.add_segment(new_segment);
                    };
                    if (it_max > max) { 
                        var new_segment := global.qmm.new_segment_inf_node();
                        new_segment.set_lb(max+1); new_segment.set_rb(it_max);
                        if (root == NULL) { -- root == NULL -- create the tree
                            root = global.qmm.new_split_inf_node();
                            root.you_are_root(vr_set_base_type_inf_MIN, 
                             vr_set_base_type_inf_MAX);
                        }; 
                        root.add_segment(new_segment);
                    };
                };
            };
            interfering.clear();
        };
    };

    //-------------------------------------------------------------------------
    check_consistency() is {
        var tmp : list of vr_set_base_type_inf;
        if (root != NULL) {
            --root.check_card();
            me.root.inorder(tmp);
            for each in tmp {
                if ((index%2)==1) { assert (tmp[index-1] <= it); }
                    else if (index != 0) { assert (tmp[index-1]+1<it); };
            };
        };
    };
    
};

};

'>
