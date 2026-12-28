## UVC MSI mode checksum: 14077414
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


extend vr_any_set {
     protected strategy : vr_set_strategy_type;
}; // extend vr_any_set 


extend vr_set {

    protected !vr_set_base_type_inf_MIN : vr_set_base_type_inf;
    protected !vr_set_base_type_inf_MAX : vr_set_base_type_inf;
    
    protected root :  vr_set_split_inf;
    protected interfering : list of qt_node_inf;
};

extend vr_set32 {

    protected root :  vr_set_split;
    protected interfering : list of qt_node;
};

//=============================================================================
struct qt_node like base_struct {
    protected parent :  vr_set_split;
    
    get_parent() :  vr_set_split is { result = parent; };
    set_parent(val :  vr_set_split)  is { parent = val; };

    protected lb : vr_set_base_type32;
    protected rb : vr_set_base_type32;
    
    get_lb() : vr_set_base_type32 is { result = lb; };
    get_rb() : vr_set_base_type32 is { result = rb; };
    set_lb(val : vr_set_base_type32) is { lb = val; };
    set_rb(val : vr_set_base_type32) is { rb = val; };
    
    -- compute (lb + rb)/2 without the risk of overflow
    get_middle() : vr_set_base_type32 is  {
        result = lb/2+rb/2+((rb%2)+(lb%2))/2;
    };

    is_segment() : bool is undefined;
    is_split()   : bool is undefined;
    is_root()    : bool is undefined;
    
    get_relevant_for_boundaries(min  : vr_set_base_type32, max  : vr_set_base_type32,
        res  : list of qt_node) is undefined;

    //get_relevant(min  : vr_set_base_type32, max  : vr_set_base_type32,
    //	  min_sz : vr_set_base_type32, max_sz :!! vr_set_base_type32,
    //	  res  : list of qt_node) is  undefined;
    
    add_segment(n : vr_set_segment) is undefined;
    unlink() is undefined;
    set_to_string() : string is undefined;
        
    inorder(res: list of vr_set_base_type32) is undefined;
    upper_segment() : vr_set_segment is undefined;
    lower_segment() : vr_set_segment is undefined;
    
    copy_recursively(parent :  vr_set_split) : qt_node is undefined;
};

//=============================================================================
struct qt_node_inf like base_struct {
    protected parent :  vr_set_split_inf;
    
    get_parent() :  vr_set_split_inf is { result = parent; };
    set_parent(val :  vr_set_split_inf)  is { parent = val; };

    lb : vr_set_base_type_inf;
    rb : vr_set_base_type_inf;
    middle : vr_set_base_type_inf;
   
    get_lb() : vr_set_base_type_inf is { result = lb; };
    get_rb() : vr_set_base_type_inf is { result = rb; };
    set_lb(val : vr_set_base_type_inf) is { lb = val; };
    set_rb(val : vr_set_base_type_inf) is { rb = val; };
    
    get_middle() is {middle = (lb+rb)>>1};

    is_segment() : bool is undefined;
    is_split()   : bool is undefined;
    is_root()    : bool is undefined;
    
    get_relevant_for_boundaries(min  : *vr_set_base_type_inf, max  : *vr_set_base_type_inf,
     res  : list of qt_node_inf) is undefined;

    add_segment(n : vr_set_segment_inf) is undefined;
    unlink() is undefined;
    set_to_string() : string is undefined;
        
    inorder(res: list of vr_set_base_type_inf) is undefined;
    upper_segment() : vr_set_segment_inf is undefined;
    lower_segment() : vr_set_segment_inf is undefined;

    copy_recursively(parent :  vr_set_split_inf) : qt_node_inf is undefined;

};
    
//=============================================================================
struct vr_set_segment like qt_node {};
struct vr_set_segment_inf like qt_node_inf {};

//=============================================================================
struct  vr_set_split like qt_node {
    
    -- branches
    protected left  :  vr_set_split;
    protected right :  vr_set_split;
    this  : vr_set_segment;    

    get_left() :  vr_set_split is { result = left; };
    get_right() :  vr_set_split is { result = right; };
    get_this() : vr_set_segment is { result = this; };
};

//=============================================================================
struct  vr_set_split_inf like qt_node_inf {
    
    -- branches
    protected left  :  vr_set_split_inf;
    protected right :  vr_set_split_inf;
    this  : vr_set_segment_inf;    

    get_left() :  vr_set_split_inf is { result = left; };
    get_right() :  vr_set_split_inf is { result = right; };
    get_this() : vr_set_segment_inf is { result = this; };
};


//=============================================================================
// Memory manager for qtree nodes
struct qtree_mem_manager like base_struct {
    new_split_node()  :  vr_set_split  is undefined;
    new_segment_node() : vr_set_segment is undefined;
    release32(n : qt_node) is undefined;
    new_split_inf_node()  :  vr_set_split_inf  is undefined;
    new_segment_inf_node() : vr_set_segment_inf is undefined;
    release_inf(n : qt_node_inf) is undefined;
};

extend global {
    qmm : qtree_mem_manager;
};
extend sys {
    init() is also {
        global.qmm = new;
    };
};

};

'>
