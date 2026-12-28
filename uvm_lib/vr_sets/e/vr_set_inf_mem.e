## UVC MSI mode checksum: 865675219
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

extend qtree_mem_manager {
--    new_segments  : int;
--    new_splits   : int;
--    total_new    : int;
    dumped_trees_inf : list of  vr_set_split_inf;
    segments_inf     : list of  vr_set_segment_inf;

    //-------------------------------------------------------------------------
    new_split_inf_node() :  vr_set_split_inf is {
        if (dumped_trees_inf.is_empty()) {
            result = new;
            total_new += 1;
            new_splits += 1;
            --assert (total_new < 10000);
        }
        else {
            result = dumped_trees_inf.pop();
            assert (result.get_parent() == NULL);
            var n : qt_node_inf;
            n = result.get_left(); if (n != NULL) { n.unlink(); release_inf(n); };
            n = result.get_right(); if (n != NULL) { n.unlink(); release_inf(n); };
            n = result.get_this(); if (n != NULL) { n.unlink(); release_inf(n); };
            result.init();
        };
    };
    
    //-------------------------------------------------------------------------
    new_segment_inf_node() :  vr_set_segment_inf is {
        if (segments_inf.is_empty()) {
            result = new;
            total_new += 1;
            new_segments += 1;
            --assert (total_new < 10000);
        }
        else {
            result = segments_inf.pop();
        };
        result.init();
    };
    
    //-------------------------------------------------------------------------
    release_inf(n : qt_node_inf) is {
        if (n.is_segment()) {
            var nc := n.as_a( vr_set_segment_inf);
            segments_inf.add(nc);
        }
        else {
            var ns := n.as_a( vr_set_split_inf);            
            dumped_trees_inf.add(ns);
        };
    };
    
    --release(n : qt_node) is only {};
    --new_segment_node() : segment is only { result = new; };
    --new_split_node() :  vr_set_split is only { result = new; };
};

};
    
'>
