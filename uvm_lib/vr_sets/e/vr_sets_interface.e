## UVC MSI mode checksum: 759725543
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

type vr_set_base_type32 : uint;                        // type of data in set32
define vr_set_base_type32_MAX MAX_UINT;                // maximum of set32 type
define vr_set_base_type32_MIN 0;                       // minimum of set32 type

type vr_set_base_type_inf : int (bits:*);              // type of data in vr_set

//  SET_STR_MAX -- maximum number of segments shown when sets are printed
//  Dots ".........." are printed for the rest
define SET_STR_MAX 10;

// We support three strategies of randomization
type vr_set_strategy_type : [random, first_fit, best_fit, last_fit];

#ifndef STANDARD_E {

//=============================================================================
// 'vr_any_set' is a parent of 'set32' and 'vr_set' 
struct vr_any_set like any_struct {

    // 'clear' -- clears the contents of the set
    clear()                   is undefined;

    // 'copy' -- copy recursively the entire structure of the set
    //copy() : vr_any_set is undefined;
    
    // 'complement' -- turns a set into its complements
    complement()              is undefined;    
    
    
    // 'add_range' -- adds all points of 'r' to the set
//    add_range(r : scalar_rl)  is undefined;
    
    // 'segment_split' -- returns a list of sets such that each set 
    // corresponds to a segment of the original set
    segment_split() : list of vr_any_set  is undefined;

    // the following methods manipulate the seed domain and the strategy
    //  used in random generation of segments
    set_strategy(st : vr_set_strategy_type) is undefined;
    get_strategy() : vr_set_strategy_type is undefined;
};


//=============================================================================
struct vr_set32 like vr_any_set {

    // 'union', 'intersect' and 'subtract' implement the corresponding 
    // set operations. The semantics, e.g. for union is 
    // this = this 'union' s
    union(s : vr_set32)       is undefined;
    intersect(s : vr_set32)   is undefined;
    subtract(s : vr_set32)    is undefined;
    
    // the following three methods add respectively a segment [min..max],
    // a point 'p' (number) and a list of points 'l' to the set
    add_segment(min : vr_set_base_type32, max : vr_set_base_type32) is undefined;
    add_point(point : vr_set_base_type32)  is {add_segment(point,point); };
    add_list(l : list of vr_set_base_type32) is {
        for each in l {add_segment(it,it);};
    };
    
    //'is_in_set' -- returns TRUE if x is in the set, FALSE otherwise
    is_in_set(x : vr_set_base_type32) : bool is undefined;
    
    //closest_from_below(x) -- return the starting address (left boundary) of
    //                     a segment closest to 'x' from below. If 'x' is
    //                     in one of the segments then left boundary
    //                     of that segment is returned.
    //
    //closest_from_above(x) -- return the starting address (left boundary) of
    //                     a segment closest to 'x' from above. If 'x' is
    //                     in one of the segments then left boundary
    //                     of that segment is returned.
    closest_from_below(x : vr_set_base_type32) : vr_set_base_type32 is undefined;
    closest_from_above(x : vr_set_base_type32) : vr_set_base_type32 is undefined;
    
    // 'to_list' -- return a list of all points in the set
    // WARNING!!! Beware of memory blow-ups! Use it only on sets including a 
    // reasonable number of points
    to_list()         : list of vr_set_base_type32 is undefined;
    
    //'to_segment_list' -- returns a list of in the form 
    // {s1;e1;s2;e2;...;sn;en}, where bi and ei represent respectively 
    // the starting and ending point of the 'i'th segment.
    to_segment_list() : list of vr_set_base_type32 is undefined;
    
    
    //-------------------------------------------------------------------------
    // 'random_span*' methods -- return a segment as a two-element list 
    // in the form {from;to}. A segment is generated according to strategy
    // (set using 'set_stratey') and using the pre-set seed domain 
    // (set using set_seed_domain'). The resulting segment is removed 
    // from the set
    // 'random_span' generates a segment of 'size' with the given alignment 
    random_span(size : vr_set_base_type32, alignment : int) : list of vr_set_base_type32 is 
        undefined;
    
    
    // 'random_span_general' allows to specify the range of sizes 
    // and the range of addresses from which the segment is generated
    random_span_general(
        min_size : vr_set_base_type32, 
        max_size : vr_set_base_type32, 
        min_address : vr_set_base_type32,
        max_address : vr_set_base_type32,
        alignment : uint) : list of vr_set_base_type32 is undefined;
        
}; // struct vr_set32 li...

//=============================================================================
struct vr_set like vr_any_set {

    // 'set_span' is the first method one needs to call after creating a new
    // 'vr_set'. 'set_soan' initializes the minimum and the maximum allowed 
    // for this set. You need to specify 'width' in bits and the signedness
    //
    // WARNING!!! Failure to initalize a newly created set can lead to
    // unexpected  results. You should only apply set operations to sets
    // initialized with the same number of bits and the same signedness.
    set_span(width : uint, signed : bool) is undefined;

    // The rest of the methods are the same as in set32 except for the
    // different base_type, of course...
    
    union(s : vr_set)       is undefined;
    intersect(s : vr_set)   is undefined;
    subtract(s : vr_set)    is undefined;
    
    add_segment(min : vr_set_base_type_inf, max : vr_set_base_type_inf) is undefined;
    add_point(point : vr_set_base_type_inf) is {add_segment(point,point); };
    add_list(l : list of vr_set_base_type_inf)     is {
        for each in l {add_segment(it,it);};
    };

    
    is_in_set(x : vr_set_base_type_inf) : bool is undefined;
    closest_from_below(x : vr_set_base_type_inf) : vr_set_base_type_inf is undefined;
    closest_from_above(x : vr_set_base_type_inf) : vr_set_base_type_inf is undefined;
    
    to_list()         : list of vr_set_base_type_inf is undefined;
    to_segment_list() : list of vr_set_base_type_inf is undefined;
    
    ---------------------------------------------------------------------------
    -- those two return and remove from the set a segment 
    -- the result is {from;to}
    random_span(size : vr_set_base_type_inf, alignment : vr_set_base_type_inf) 
      : list of vr_set_base_type_inf is undefined;
    
    random_span_general(
        min_size : vr_set_base_type_inf, 
        max_size : vr_set_base_type_inf, 
        min_address : vr_set_base_type_inf,
        max_address : vr_set_base_type_inf,
        alignment : vr_set_base_type_inf) : list of vr_set_base_type_inf is undefined;
    
    
}; // struct vr_set ...

};

'>
   
