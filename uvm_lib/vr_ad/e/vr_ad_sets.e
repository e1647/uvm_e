~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_sets.e

Title       : vr_sets wrapper

Created     : 2003

Description : 2015: using Specman Set, stopped using vr_set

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

#ifndef VR_AD_USE_VR_SET {

type vr_set_strategy_type : [random, first_fit, best_fit, last_fit];


#ifndef STANDARD_E { 

extend vr_ad_set {
    !set : set;

    policy : vr_ad_set_policy_t;
    
    init_set() is empty;
    
    set_size(lsize : uint) is {
        size = lsize;
        if size > 32 {
            set_kind = SET_INF;
        };
        init_set();
    };
    
    set_inf_size(lsize : uint) is undefined;
    add_segment(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is undefined;
    random_span_general(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                        min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                        alignment : vr_ad_addr_t)  : list of vr_ad_addr_t is {
        assert min_size <= max_size
          else error("Incorrect parameter for set allocation.\n",
                     "Requested max size (",max_size,
                     ") cannot be smaller than requested min size (",min_size,")");
        assert min_addr <= max_addr
          else error("Incorrect parameter of for allocation.\n",
                     "Requested max address (",max_addr,
                     ") cannot be smaller than requested min address (",min_addr,")");
        assert alignment > 0;
    };
    alloc(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
          min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
          alignment : vr_ad_addr_t)  : vr_ad_set is undefined;
    union(ad_set : vr_ad_set) is undefined;
    intersect(ad_set : vr_ad_set)  is undefined;
    subtract(ad_set : vr_ad_set) is undefined;
    is_in_set(addr : vr_ad_addr_t) : bool is undefined;
    
    // For compatability, 
    set_strategy(st : vr_set_strategy_type) is {
        set_policy(st == random    ? RANDOM :
                   st == first_fit ? FIRST_FIT :
                   st == last_fit  ? LAST_FIT :
                   BEST_FIT);
    };
    get_strategy() :  vr_set_strategy_type is {
        var st := get_policy();
        result = (st == RANDOM  ? random:
                  st == FIRST_FIT ? first_fit:
                  st == LAST_FIT ? last_fit:
                  best_fit);
    };
    
    complement() is undefined;
    
    alloc(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t, 
          min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
          alignment : vr_ad_addr_t)  : vr_ad_set is {
        var l := random_span_general(min_size, max_size, min_addr, 
                                     max_addr, alignment);
        if l is not empty {
            result = new vr_ad_set;
            result.set_size(VR_AD_ADDRESS_WIDTH);
            result.add_segment(l[0],l[1]);
            result.set_policy(get_policy());
        };
    };
   
    closest_from_below(addr : vr_ad_addr_t) : vr_ad_addr_t is undefined;
    closest_from_above(addr : vr_ad_addr_t) : vr_ad_addr_t is undefined;
    clear() is undefined;
    
    set_policy(n_policy : vr_ad_set_policy_t) is {
        policy = n_policy;
    };
    get_policy() : vr_ad_set_policy_t is {
        result = policy;
    };
    
            
    copy() : vr_ad_set is only {
        result = new;
        result.size = size;
        result.set = set;
    };
    
    init_set() is also {
        set = [];
    };
    post_generate() is also {
        init_set();
    };
    get_address() : vr_ad_addr_t is {
        // return the first - lowest - element in the list 
        if set is empty {return 0};
        result = set.min();
    };
    get_size() : int(bits:*) is {
        // calculate size of set - "occupied" address
        result = set.size();
    };
    
        
    
    add_segment(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
        assert max_addr >= min_addr; 
        var new_set := [min_addr..max_addr];
        set = set.union(new_set); 
    };
    
    
'>
      find_first_fit(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                   min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                   alignment : vr_ad_addr_t) : set is {

        var pos_in_set : int  (bits : VR_AD_ADDRESS_WIDTH);
        var all_subsets := set.get_all_ranges();

        // go over them until finds the first the fits
        for each (sr) in all_subsets  {
            if sr.min() > max_addr {
                break;
            };
            if sr.max() < min_addr {
                continue;
            };                
            
            if allign_address ( TRUE, sr.max() - min_size, alignment) 
              + min_size > sr.max() {
                continue;
            };
            
            if sr.size() < min_size {
                continue;
            };
            pos_in_set =  ((min( sr.max(), max_addr) - 
                              max(sr.min(), min_addr) - min_size) / alignment) + 1;

            if pos_in_set >= 1 {
                result = sr;
                break;
            };
        };
    };
<'    
    find_last_fit(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                  min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                  alignment : vr_ad_addr_t) : set is {

        var pos_in_set : int  (bits : VR_AD_ADDRESS_WIDTH);
        var all_subsets := set.get_all_ranges();
        
        // go over them - in reverse order - until finds the first the fits

        for each (sr) in reverse all_subsets  {
            if sr.min() > max_addr {
                continue;
            };
            if sr.max() < min_addr {
                break;
            };                
            if sr.size() < min_size {
                continue;
            };
            if sr.min() + min_size > sr.max() {
                continue;
            };   
            pos_in_set =  ((min( sr.max(), max_addr) - 
                              max(sr.min(), min_addr) - min_size) / alignment) + 1;

            if pos_in_set >= 1 {
                result = sr;
                break;
            };
        };
    };
    
    // smallest segment that can fill requested
    find_first_best_fit(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                        min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                        alignment : vr_ad_addr_t, best : bool) : set is {

        var pos_in_set : int  (bits : VR_AD_ADDRESS_WIDTH);
        var smallest_so_far : set;
        var found_first_fit : bool = FALSE;
        var all_subsets := set.get_all_ranges();

        // go over them - until finds the smallest one that fits
        for each (sr) in  all_subsets {
            if sr.min() > max_addr {
                break;
            };
            if sr.max() < min_addr {
                continue;
            };                
            if sr.size() < min_size {
                continue;
            };
            if sr.min() + min_size > sr.max() {
                continue;
            };
            // smallest addr + smallest size should be < sr.max()
            // or else - this sr aint big enough
            if allign_address ( TRUE, max(sr.min(), min_addr), alignment) 
              + min_size > sr.max() {
                continue;
            };
            
 
            pos_in_set =  ((min( sr.max(), max_addr) - 
                              max(sr.min(), min_addr) - min_size) / alignment) + 1;

            if pos_in_set >= 1 {
                if !best {
                    // found a fit, return it
                    result = sr;
                    return result;
                };
                if sr.size() == min_size {
                    smallest_so_far = sr;
                    // this is as small as we can get
                    break;
                };
                
                if not found_first_fit {
                    smallest_so_far = sr;
                    found_first_fit = TRUE;
                } else {
                    if sr.size() < smallest_so_far.size() {
                        smallest_so_far = sr; 
                    };
                };
                
            };
        };
        result = smallest_so_far;
    };
    
    calc_num_of_pos (min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t,
                     sr       : set,
                     min_size : vr_ad_addr_t, max_size     : vr_ad_addr_t, 
                     alignment : vr_ad_addr_t) :  int  (bits : VR_AD_ADDRESS_WIDTH) is {
       
        
        var next_align := (max(min_addr, sr.min()) % alignment == 0) ?
                             0 : alignment - (max(min_addr, sr.min()) % alignment);
        
        var space :  vr_ad_addr_int = 
          min(max_addr, sr.max()) - (max(min_addr, sr.min()) + next_align + min_size);
        
        if space < 0 {
            // no space here
            return 0;
        };
        result = space/ alignment + 1;
        
    };
    
    find_random_fit(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                    min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                    alignment : vr_ad_addr_t) : list of vr_ad_addr_t is {
        
        var pos_in_set  : int  (bits : VR_AD_ADDRESS_WIDTH);
        var num_of_pos  : int  (bits : VR_AD_ADDRESS_WIDTH) = 0;
        var chosen_pos  : int  (bits : VR_AD_ADDRESS_WIDTH);
        var chosen_sr   : set;
        var chosen_addr : vr_ad_addr_t;
        var chosen_size : vr_ad_addr_t;
        var all_subsets := set.get_all_ranges();
       
        // find how many possiblities exist, and then - randomly pick one
        
        for each (sr) in all_subsets {
        
            if sr.min() > max_addr {
                break;
            };
            if sr.max() < min_addr {
                continue;
            };                
            if sr.size() < min_size {
                continue;
            };
            
            //pos_in_set =  ((min( sr.max(), max_addr) - 
            //max(sr.min(), min_addr) - min_size) / alignment) + 1;
            pos_in_set = calc_num_of_pos(min_addr, max_addr, sr,
                                         min_size, max_size, alignment );
            if pos_in_set > 0 {
                num_of_pos +=  pos_in_set;
            };
            
        };
        
        if num_of_pos <= 0 { 
            return ({});
        };
        
        // chose a random position 
        chosen_pos = dist_uniform(1, num_of_pos);
    
        
        // find the set that contains the position we chose, so that can know
        // its size
       
        for each (sr) in all_subsets {
            if sr.min() > max_addr {
                break;
            };
            
            if sr.max() < min_addr {
                continue;
            };
            
            if sr.size() < min_size {
                continue;
            };
            
            // how many possibilities in this sub set
            //pos_in_set = ((min( sr.max(), max_addr) -  
            //max(sr.min(), min_addr) - min_size ) / alignment) + 1; 
            pos_in_set = calc_num_of_pos(min_addr, max_addr, sr,
                                         min_size, max_size, alignment );
            if pos_in_set > 0 {
                if pos_in_set < chosen_pos {
                    // not here, deduct, and continue to next sub-set
                    chosen_pos -= pos_in_set;
                } else {
                    chosen_sr = sr;
                    break;
                };
            };
        }; // for each (sr) in all_subsets 
        
        // got here, we have a chosen_pos
        // the address of this position
        chosen_addr = max(min_addr, chosen_sr.min()) + (chosen_pos-1) * alignment;
        
        
        // Fix chosen_addr, if required, based on alignment requested
        if alignment == 0 or chosen_addr % alignment == 0 {
            chosen_addr = chosen_addr;
        } else {
            chosen_addr = chosen_addr + alignment - (chosen_addr % alignment);
        };

        // last thing - pick a randm size, that fits chosen_addr and set size
        // verify the algorithm returns right number of pos
        check that min(max_size, chosen_sr.max() - chosen_addr) >= min_size;
        chosen_size = dist_uniform(min_size, 
                                        min(max_size, chosen_sr.max() - chosen_addr));

        var new_s := [chosen_addr..chosen_addr + chosen_size];
        set = set.diff(new_s);
    
        result.add(chosen_addr); 
        result.add(chosen_addr + chosen_size);
    };
 
    
    allign_address( up : bool, 
                    chosen_addr : vr_ad_addr_t, 
                    alignment  : vr_ad_addr_t) : vr_ad_addr_t is {
        
        if alignment == 0 or chosen_addr % alignment == 0 {
            result = chosen_addr;
            return result;
        };
        
        // Fix chosen_addr,  based on alignment requested
        if up {           
            // closest address above, that is aligned
            result = chosen_addr + alignment - (chosen_addr % alignment);
        } else {
            // closest address below, that is aligned
            result = chosen_addr - chosen_addr % alignment;
        };
    };
    
    //
    // returns the min and max of a new set, within my set, adhering the request,
    // and remove this set from me
    
    random_span_general(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
                        min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
                        alignment : vr_ad_addr_t) : list of vr_ad_addr_t is also {
        
        var chosen_sr   : set;
        var chosen_addr : vr_ad_addr_t;

        var max_size_p  : vr_ad_addr_t = 0;
        var chosen_size : vr_ad_addr_t = 0;

        if get_policy() == RANDOM {
            result = find_random_fit(min_size, max_size,
                                     min_addr, max_addr, 
                                     alignment);
            return result;
        };

        
        // All other policies handeled here:        
        
        
        // Pick the last subset that fits, and within it,
        // pick the last address that is aligned
        if get_policy() == LAST_FIT {
            chosen_sr = find_last_fit(min_size, max_size,
                                      min_addr, max_addr, 
                                      alignment);
            if chosen_sr is empty {
                return result;
            };
            // minimal possible highest address - end of range
            max_size_p =  min(max_addr, chosen_sr.max());
            chosen_addr = allign_address(FALSE, // align down
                                         max_size_p - min_size,
                                         alignment);
            // end of range - address
            chosen_size = min(min_size, max_size_p - chosen_addr);
        };
        
        // In this both we pick a subset that fits, and then - 
        // choose the first alligned address
        if get_policy() == FIRST_FIT or 
          get_policy() == BEST_FIT {
            var best :=  get_policy() == BEST_FIT;
           
            chosen_sr = find_first_best_fit(min_size, max_size,
                                            min_addr, max_addr, 
                                            alignment, best);
           
            if chosen_sr is empty {
                return result;
            };
            
            // pick the first aligned address
            chosen_addr = allign_address(TRUE, // align up
                                         max(min_addr, chosen_sr.min()),
                                         alignment);
            // random size
            max_size_p = min (max_size, chosen_sr.max() - chosen_addr);
            assert max_size_p >= min_size;
            chosen_size = dist_uniform(min_size, max_size_p);
        };
                    

        // Finalize
        var new_s := [chosen_addr..chosen_addr + chosen_size];
        set = set.diff(new_s);
        
        result.add(chosen_addr); 
        result.add(chosen_addr + chosen_size); 
           
    };
    // list in form of
    // {s1; e1; s2; e2} - start and end of each segment
    segments_to_list() : list of vr_ad_addr_t is {
        var all_subsets := set.get_all_ranges();

        for each (sr) in all_subsets {
            result.add(sr.min());
            result.add(sr.max());
        };
    };

    union(ad_set : vr_ad_set) is {
        set = set.union(ad_set.set);
    };
    intersect(ad_set : vr_ad_set) is {
        set = set.intersect(ad_set.set);
    };
    
    subtract(ad_set : vr_ad_set) is {
        set = set.diff(ad_set.set);
    };
       
    is_in_set(addr : vr_ad_addr_t) : bool is {
        result = addr in set;
    };
    
   
    complement() is {
        var max : vr_ad_addr_t;
        max = ~0;
        var full : set = [0..max];
        set = full.diff(set);
    };
        
        
    to_string() : string is only {
            result = set.to_string();
    };
    

       
    // [x..y, w..z]    
    // addr < x return addr
    // addr >= x and <= y - return x,
    // add > y and < w return x
    // addr >= w and <= z - return w,
    // when < x  - return addr
    // when > z - > return w 
    closest_from_below(addr : vr_ad_addr_t) : vr_ad_addr_t is {
        if set is empty {
            return addr;
        };

        if addr <= set.min() {
            return addr;
        };
    
        var t := set.get_range_below(addr);
        result = t.min();  
    };
    
    // [x..y, w..z]    
    // addr < x return x
    // addr >= x and <= y - return x,
    // addr > y and < w return w
    // addr >= w and <= z - return w,
    // add > z return addr
    closest_from_above(addr : vr_ad_addr_t) : vr_ad_addr_t is {        
        if set is empty {
            return addr;
        };
        if addr <= set.min() {
            return set.min();
        };
        if addr > set.max() {
            return addr;
        };
                
        var t := set.get_range_above(addr);
        result = t.min();    
    };
    
    clear() is {
        set = [];
    }; 
};  // extend vr_ad_set

}; // #ifndef STANDARD_E {
}; // #ifndef VR_AD_USE_VR_SET 

'>




Fall back : for using vr_set and not Specman's native Sets

<'
#ifdef VR_AD_USE_VR_SET {


#ifndef STANDARD_E {

type vr_ad_set_policy_t : [RANDOM, FIRST_FIT, BEST_FIT, LAST_FIT];
extend vr_ad_set {
   
   init_set() is empty;
    
   set_size(lsize : uint) is {
      size = lsize;
      if size > 32 {
         set_kind = SET_INF;
      };
      init_set();
   };
    
   set_inf_size(lsize : uint) is undefined;
   add_segment(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is undefined;
   random_span_general(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
    min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    alignment : vr_ad_addr_t)  : list of vr_ad_addr_t is {
      assert min_size <= max_size
        else error("Incorrect parameter for set allocation.\n",
         "Requested max size (",max_size,
         ") cannot be smaller than requested min size (",min_size,")");
      assert min_addr <= max_addr
        else error("Incorrect parameter of for allocation.\n",
         "Requested max address (",max_addr,
         ") cannot be smaller than requested min address (",min_addr,")");
   };
   alloc(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
    min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    alignment : vr_ad_addr_t)  : vr_ad_set is undefined;
   union(ad_set : vr_ad_set) is undefined;
   intersect(ad_set : vr_ad_set)  is undefined;
   subtract(ad_set : vr_ad_set) is undefined;
   is_in_set(addr : vr_ad_addr_t) : bool is undefined;
   set_strategy(st : vr_set_strategy_type) is undefined;
   get_strategy() :  vr_set_strategy_type is undefined;
   complement() is undefined;
   segments_to_list() : list of vr_ad_addr_t is undefined;
   
   alloc(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t, 
    min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    alignment : vr_ad_addr_t)  : vr_ad_set is {
      var l := random_span_general(min_size, max_size, min_addr, 
       max_addr, alignment);
      if l is not empty {
         result = new vr_ad_set;
         result.set_size(VR_AD_ADDRESS_WIDTH);
         result.add_segment(l[0],l[1]);
         result.set_strategy(get_strategy());
      };
   };
   
   closest_from_below(x : vr_ad_addr_t) : vr_ad_addr_t is undefined;
   closest_from_above(x : vr_ad_addr_t) : vr_ad_addr_t is undefined;
   clear() is undefined;
   
   set_policy(policy : vr_ad_set_policy_t) is {
       set_strategy(
         policy == RANDOM    ? random    :
         policy == FIRST_FIT ? first_fit :
         policy == LAST_FIT  ? last_fit  :
         best_fit);
   };
    
    when SET_32 vr_ad_set {
       !set : vr_set32;
       
       copy() : vr_ad_set is only {
          result = new;
          result.size = size;
          result.set_kind = SET_32;
          result.as_a(SET_32 vr_ad_set).set = set.copy();
       };
       
       init_set() is also {
          set = new;
       };
       post_generate() is also {
          init_set();
       };
       get_address() : vr_ad_addr_t is {
          result = set.to_segment_list().top0(); 
       };
       get_size() : int(bits:*) is {
          var l := set.to_segment_list();
          for i from 0 to l.size()-1 step 2 {
             result += l[i+1]-l[i]+1;
          };
       };
       add_segment(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
          assert max_addr >= min_addr; 
          set.add_segment(min_addr,max_addr); 
       };
       random_span_general(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
        min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
        alignment : vr_ad_addr_t) : list of vr_ad_addr_t is also {
          var l := set.random_span_general(min_size,max_size,min_addr,max_addr,alignment);
          result = l.as_a(list of vr_ad_addr_t);
       };
       union(ad_set : vr_ad_set) is {
          if ad_set is a SET_32 vr_ad_set (set32) {
             set.union(set32.set)
          } else {
             error("No support for union of set32 with set_inf");
          };
       };
       intersect(ad_set : vr_ad_set) is {
          if ad_set is a SET_32 vr_ad_set (set32) {
             set.intersect(set32.set);
          } else {
             error("No support for union of set32 with set_inf");
          };
       };
       subtract(ad_set : vr_ad_set) is {
          if ad_set is a SET_32 vr_ad_set (set32) {
             set.subtract(set32.set);
          } else {
             error("No support for union of set32 with set_inf");
          };
       };
       
       is_in_set(addr : vr_ad_addr_t) : bool is {
          result = set.is_in_set(addr);
       };
       set_strategy(st : vr_set_strategy_type) is {
          set.set_strategy(st);
       };
       get_strategy() :  vr_set_strategy_type is {
          result = set.get_strategy();
       };
       complement() is {
          set.complement();
       };
       to_string() : string is only {
          if set != NULL {
             result = set.to_string();
          };
       };
       segments_to_list() : list of vr_ad_addr_t is {
          result.add(set.to_segment_list().as_a(list of vr_ad_addr_t));
       };
       
       closest_from_below(x : vr_ad_addr_t) : vr_ad_addr_t is {
          result = set.closest_from_below(x).as_a(vr_ad_addr_t);
       };
       closest_from_above(x : vr_ad_addr_t) : vr_ad_addr_t is {
           result = set.closest_from_above(x).as_a(vr_ad_addr_t);
       };
       clear() is {
          set.clear();
       };
       
    };
    when SET_INF vr_ad_set {
       !set : vr_set;
       
       copy() : vr_ad_set is only {
          result = new;
          result.size = size;
          result.set_kind = SET_INF;
          result.as_a(SET_INF vr_ad_set).set = set.copy();
       };
       
       init_set() is also {
          set = new;
          set.set_span(size,FALSE);          
       };
       post_generate() is also {
          init_set();
       };
       get_address() : vr_ad_addr_t is {
          result = set.to_segment_list().top0();   
       };
       get_size() : int(bits:*) is {
          var l := set.to_segment_list();
          for i from 0 to l.size()-1 step 2 {
             result += l[i+1]-l[i]+1;
          };
       };
       add_segment(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
          assert max_addr >= min_addr; 
          set.add_segment(min_addr,max_addr); 
       };
       random_span_general(min_size : vr_ad_addr_t, max_size : vr_ad_addr_t,
        min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
        alignment : vr_ad_addr_t) : list of vr_ad_addr_t is also {
          var l := set.random_span_general(min_size,max_size,min_addr,max_addr,alignment);
          result = l.as_a(list of vr_ad_addr_t);
       };
       union(ad_set : vr_ad_set) is {
          if ad_set is a SET_INF vr_ad_set (set_inf) {
             set.union(set_inf.set)
          } else {
             error("No support for union of set32 with set_inf");
          };
       };
       
       intersect(ad_set : vr_ad_set) is {
          if ad_set is a SET_INF vr_ad_set (set_inf) {
             set.intersect(set_inf.set);
          } else {
             error("No support for intersect of set32 with set_inf");
          };
       };
       
       subtract(ad_set : vr_ad_set) is {
          if ad_set is a SET_INF vr_ad_set (set_inf) {
             set.subtract(set_inf.set);
          } else {
             error("No support for subtract of set32 with set_inf");
          };
       };
       
       is_in_set(addr : vr_ad_addr_t) : bool is {
          result = set.is_in_set(addr);
       };
       
       set_strategy(st : vr_set_strategy_type) is {
          set.set_strategy(st);
       };
       get_strategy() :  vr_set_strategy_type is {
          result = set.get_strategy();
       };
       complement() is {
          set.complement();
       };
       to_string() : string is only {
          if set != NULL {
             result = set.to_string();
          };
       };
       segments_to_list() : list of vr_ad_addr_t is {
          result.add(set.to_segment_list().as_a(list of vr_ad_addr_t));
       };
       closest_from_below(x : vr_ad_addr_t) : vr_ad_addr_t is {
          result = set.closest_from_below(x).as_a(vr_ad_addr_t);
       };
       closest_from_above(x : vr_ad_addr_t) : vr_ad_addr_t is {
           result = set.closest_from_above(x).as_a(vr_ad_addr_t);
       };
       clear() is {
          set.clear();
       };
    };
 };
   
};

}; // #ifdef VR_AD_USE_VR_SET {

'>