## UVC MSI mode checksum: 189000192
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
    new_segments  : int;
    new_splits   : int;
    total_new    : int;
    dumped_trees : list of vr_set_split;
    segments     : list of vr_set_segment;

    //-------------------------------------------------------------------------
    new_split_node() : vr_set_split is {
        if (dumped_trees.is_empty()) {
            result = new;
            total_new += 1;
            new_splits += 1;
            --assert (total_new < 10000);
        }
        else {
            result = dumped_trees.pop();
            assert (result.get_parent() == NULL);
            var n : qt_node;
            n = result.get_left(); if (n != NULL) { n.unlink(); release32(n); };
            n = result.get_right(); if (n != NULL) { n.unlink(); release32(n); };
            n = result.get_this(); if (n != NULL) { n.unlink(); release32(n); };
            result.init();
        };
    };
    
    //-------------------------------------------------------------------------
    new_segment_node() : vr_set_segment is {
        if (segments.is_empty()) {
            result = new;
            total_new += 1;
            new_segments += 1;
            --assert (total_new < 10000);
        }
        else {
            result = segments.pop();
        };
        result.init();
    };
    
    //-------------------------------------------------------------------------
    release32(n : qt_node) is {
        if (n.is_segment()) {
            var nc := n.as_a(vr_set_segment);
            segments.add(nc);
        }
        else {
            var ns := n.as_a(vr_set_split);            
            dumped_trees.add(ns);
        };
    };
    
    --release32(n : qt_node) is only {};
    --new_segment_node() : vr_set_segment is only { result = new; };
    --new_split_node() : vr_set_split is only { result = new; };
};

};
    
'>
