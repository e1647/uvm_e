## UVC MSI mode checksum: 4172632983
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

extend vr_set32 {
    uint_rnd(min_val: uint,max_val:uint):uint is {
        assert min_val<= max_val else error(min_val," > ",max_val);
        var gap :uint;
        gen gap keeping {
            it <= max_val - min_val;
        };
        return min_val + gap;
    };
    set_strategy(st : vr_set_strategy_type) is { strategy = st};
    get_strategy() : vr_set_strategy_type is { result = strategy};
    
    
    -- Cache
    cache_initialized : bool; -- so, we make sure to initialize it first time
    prev_min_addr     : vr_set_base_type32;
    prev_max_addr     : vr_set_base_type32;
    prev_min_size     : vr_set_base_type32;
    prev_max_size     : vr_set_base_type32;
    prev_alignment    : uint;
    prev_strategy     : vr_set_strategy_type;
    segment_bag       : list of vr_set_segment;
    segment_bag_add   : list of vr_set_segment;
    -- End cache
    
    //-------------------------------------------------------------------------
    random_span(size : vr_set_base_type32, alignment : int) : list of vr_set_base_type32 is {
        result = random_span_general(size,size,0,vr_set_base_type32_MAX,alignment);
    };
    
    //-------------------------------------------------------------------------
    random_span_general(
        min_size : vr_set_base_type32, 
        max_size : vr_set_base_type32, 
        min_address : vr_set_base_type32,
        max_address : vr_set_base_type32,
        alignment : uint) : list of vr_set_base_type32 is {
        
        assert (alignment > 0);
        result.clear();
        if (root != NULL) {
            
            if (cache_initialized and 
                prev_min_size == min_size and 
                prev_max_size == max_size and
                prev_min_addr == min_address and
                prev_max_addr == max_address and
                prev_alignment == alignment and
                prev_strategy == strategy) { 
                -- do nothing
                ;
            }
            else {
                segment_bag.clear();
                me.root.get_relevant_segments(min_address, max_address, 
                    min_size, max_size, alignment, segment_bag);
                prev_min_size = min_size;
                prev_max_size = max_size;
                prev_min_addr = min_address;
                prev_max_addr = max_address;
                prev_alignment = alignment;
                prev_strategy = strategy;
                cache_initialized = TRUE;
                if (strategy == best_fit) {
                    segment_bag = segment_bag.sort(it.get_rb()-it.get_lb());
                };
            };
            
            if (!segment_bag.is_empty()) {
                var rnd_segment : uint;
                case (strategy) {
                    random : { 
                        rnd_segment = uint_rnd(0,
                            segment_bag.size()-1); 
                    };
                    [first_fit, best_fit] : { rnd_segment = 0; };
                    last_fit: { rnd_segment = segment_bag.size()-1; };
                };
                
                var seg := segment_bag[rnd_segment];
                var lb := max(seg.get_lb(),min_address);
                var rb := min(seg.get_rb(),max_address);
                
                var lb_min := ((lb % alignment) == 0) ? lb :
                    lb + alignment - (lb % alignment);
                var lb_max := rb - min_size; lb_max -= (lb_max % alignment);

                var lb_rnd : vr_set_base_type32;
                
                case (strategy) {
                    random: { 
                        lb_rnd = uint_rnd(lb_min,lb_max); 
                        lb_rnd -= (lb_rnd % alignment);
                    };
                    [first_fit, best_fit] : { lb_rnd = lb_min; };
                    last_fit              : { lb_rnd = lb_max; };
                };
                    
                var rb_rnd := 
                    uint_rnd(lb_rnd+min_size,min(lb_rnd+max_size,rb));
                
                result.add(lb_rnd);
                result.add(rb_rnd);
                
                me.remove_segment(lb_rnd,rb_rnd);
                segment_bag_add.clear();
                if (me.root != NULL) {
                   me.root.get_relevant_segments(lb, rb,
                    min_size, max_size, alignment,segment_bag_add);
                };
                if (segment_bag_add.is_empty()) {
                    if (strategy == random) {
                        segment_bag.fast_delete(rnd_segment);
                    }
                    else {
                        segment_bag.delete(rnd_segment);
                    };
                }
                else {
                    for each in segment_bag_add {
                        if (index == 0) {
                            segment_bag[rnd_segment] = it;
                        }
                        else {
                            segment_bag.add(it);
                        };
                    };
                };
            };
        };
    };

    //-------------------------------------------------------------------------
    add_segment(min : vr_set_base_type32, max : vr_set_base_type32) is also {
        cache_initialized=FALSE;
    };

    //-------------------------------------------------------------------------
    remove_segment(min : vr_set_base_type32, max : vr_set_base_type32) is also {
        cache_initialized=FALSE;
    };
};
 
};

'>
