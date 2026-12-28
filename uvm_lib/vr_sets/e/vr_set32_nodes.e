## UVC MSI mode checksum: 3797834631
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

//=============================================================================

extend qt_node {

    void_top() : qt_node is {
        result = me;
        
        if (!me.is_root()) {
            var my_parent := me.get_parent();
            
            var cnt : int = 0;
            
            if (my_parent.get_left() != NULL) { cnt += 1; };
            if (my_parent.get_right() != NULL) { cnt += 1; };
            if (my_parent.get_this() != NULL) { cnt += 1;};
            
            if (cnt == 1) {
                result = my_parent.void_top();
            };
            
        };
    };
};
    
//=============================================================================
extend vr_set_segment {
    
    
    //-------------------------------------------------------------------------
    is_split()   : bool is { result = FALSE; };
    is_segment() : bool is { result = TRUE; };
    is_root()    : bool is { result = FALSE; }; -- segment cannot be root

    init() is also {
        parent = NULL;
    };

    //-------------------------------------------------------------------------
    copy_recursively(new_parent :  vr_set_split) : vr_set_segment is {
        result = global.qmm.new_segment_node();
        result.rb = rb;
        result.lb = lb;
        result.parent = new_parent;
    }; // copy_recursivel...
    
    //-------------------------------------------------------------------------
    get_relevant_for_boundaries(min  : vr_set_base_type32, max  : vr_set_base_type32,
        res  : list of qt_node) is  {
        
        assert (min <= max);
        
        var me_min := me.get_lb();
        var me_max := me.get_rb();
        
        if ((max >= me_min) && (min <= me_max)) {
            res.add(me);
        };
    };

    
    //-------------------------------------------------------------------------
    get_relevant_segments(min  : vr_set_base_type32, max  : vr_set_base_type32,
        min_sz : vr_set_base_type32, max_sz : vr_set_base_type32, alignment : uint,
        res  : list of vr_set_segment) is {
        assert (min <= max);
        
        // [lb..rb] is an intersection between this segment and [min..max]
        var llb := max(me.get_lb(),min);
        var lrb := min(me.get_rb(),max);
        
        if ((llb % alignment) != 0) { 
            -- align to the next appropriate
            llb = llb + alignment - (llb % alignment);
        };
        
        // if the result is an appropriate segment 
       if ((llb <= lrb) and (lrb-llb >= min_sz)) {
          -- Fix a bug when lb+min_sz exceeds 32 bit
          -- (lb + min_sz) <= rb) { // also implicitly checking lb <= rb
            res.add(me);
        };
    };
    
    //-------------------------------------------------------------------------
    unlink() is {
        var my_parent := me.get_parent();
        my_parent.this = NULL;
        me.parent = NULL;
        //my_parent.update(-1,get_lb()-get_rb());
    };
    
    
    //-------------------------------------------------------------------------
    set_to_string() : string is {
        var l := me.get_lb();
        var r := me.get_rb();
        if (l == r) {
            result = append(l);
        }
        else {
            result = append(l,"..",r);
        };
    };
    
    //-------------------------------------------------------------------------
    inorder(res : list of vr_set_base_type32) is {
        res.add(me.get_lb());
        res.add(me.get_rb());
    };
    
    //-------------------------------------------------------------------------
    upper_segment() : vr_set_segment is {
        result = me;
    }; // upper_segment()...
    
    //-------------------------------------------------------------------------
    lower_segment() : vr_set_segment is {
        result = me;
    }; // lower_segment()...
};

//=============================================================================
extend  vr_set_split {
    
    count_split_nodes() : int is {
        var ln : int = 0;
        var rn : int = 0;
        if (left != NULL) { ln = left.count_split_nodes(); };
        if (right != NULL) { rn = right.count_split_nodes(); };
        result = ln + rn + 1;
    };
    
    is_split()   : bool is { result = TRUE; };
    is_segment() : bool is { result = FALSE; };
    is_root()   : bool is { result = (me.get_parent() == me); };

    //-------------------------------------------------------------------------
    init() is also {
        left = NULL; right = NULL; this = NULL;
    };

    //-------------------------------------------------------------------------
    copy_recursively(new_parent :  vr_set_split) :  vr_set_split is {
        result = global.qmm.new_split_node();
        result.lb = lb;
        result.rb = rb;
        result.parent = new_parent;
        if (left != NULL) {
            result.left = left.copy_recursively(result);
        }; // if (left != NUL...
        if (right != NULL) {
            result.right = right.copy_recursively(result);
        }; // if (right != NUL...
        if (this != NULL) {
            result.this = this.copy_recursively(result);
        }; // if (this != NUL...
    }; // copy_recursivel...

    //-------------------------------------------------------------------------
    you_are_root() is  { 
        me.parent = me; 
        lb = vr_set_base_type32_MIN;
        rb = vr_set_base_type32_MAX;
    };
    
    //-------------------------------------------------------------------------
    get_relevant_for_boundaries(min  : vr_set_base_type32, max  : vr_set_base_type32,
        res  : list of qt_node) is {
        
        assert (min <= max);

        if ((min < me.get_lb()) && (me.get_rb() < max)) { -- entire segment
            res.add(me);
        }
        else {
            var middle := get_middle();
            if ((left != NULL) && (min <= middle)) { 
                me.left.get_relevant_for_boundaries(min,max,res);
            };
            if (this != NULL) { 
                this.get_relevant_for_boundaries(min,max,res); 
            };
            if ((right != NULL) && (max >= middle)) { 
                me.right.get_relevant_for_boundaries(min,max,res) 
            };
        };
    };

    //-------------------------------------------------------------------------
    get_relevant_segments(min  : vr_set_base_type32, max  : vr_set_base_type32,
        min_sz : vr_set_base_type32, max_sz : vr_set_base_type32, alignment : uint,
        res  : list of vr_set_segment) is {
        
        assert (min <= max);
        assert (min_sz <= max_sz);
        
        var len := me.get_rb()-me.get_lb();

        var middle := get_middle();
        if ((left != NULL) && (min <= middle)) { 
            left.get_relevant_segments(min,max,min_sz,max_sz,alignment,res);
        };
        if (this != NULL) { 
            this.get_relevant_segments(min,max,min_sz,max_sz,alignment,res); 
        };
        if ((right != NULL) && (max >= middle)) { 
            right.get_relevant_segments(min,max,min_sz,max_sz,alignment,res) 
        };
    };
    
    //-------------------------------------------------------------------------
    add_segment(s : vr_set_segment) is {
        var s_min := s.get_lb();
        var s_max := s.get_rb();
        var my_x := get_middle();
        
        if ((s_min <= my_x) && (my_x <= s_max)) {
            assert (this == NULL);
            this = s;
            s.parent = me;
        }
        else if (s_max < my_x) { -- left 
            if (left == NULL) {
                left = global.qmm.new_split_node();
                left.parent = me;
                left.lb = lb;
                left.rb = my_x;
            };
            left.add_segment(s);
        } else { -- right
            if (right == NULL) {
                right = global.qmm.new_split_node();
                right.parent = me;
                right.rb = rb;
                right.lb = my_x+1;
            };
            right.add_segment(s);
        };
    };
    
        
    //-------------------------------------------------------------------------
    unlink() is {
        var my_parent := get_parent();
        if (my_parent.left == me) { my_parent.left = NULL; };
        if (my_parent.right == me) { my_parent.right = NULL; };
        me.parent = NULL;
    };
    
    //-------------------------------------------------------------------------
    set_to_string() : string is {
        var po : list of vr_set_base_type32;-- = unsafe_new;
        po.clear();
        
        var po_str : list of string = unsafe_new;
        var inf : bool = FALSE;
        me.inorder(po);
        var i : int = 0;
        
        while (i < po.size()) {
            if ((i < SET_STR_MAX) || ((po.size()-i) < SET_STR_MAX)) {
                if (po[i] == po[i+1]) {
                    po_str.add(append(po[i]));
                }
                else {
                    po_str.add(append(po[i],"..",po[i+1]));
                };
            }
            else if (!inf) {
                po_str.add("........");
                inf = TRUE;
            };
            i += 2;
        };
        
        result = str_join(po_str,",");
        po_str.clear();
        --unsafe_free_list(po_str.unsafe());
        
        po.clear();
        --unsafe_free_list(po.unsafe());
        
    };

    //-------------------------------------------------------------------------
    inorder(res : list of vr_set_base_type32) is {
        
        if (left != NULL) {
            left.inorder(res);
        };
        if (this != NULL) {
            res.add(this.lb);
            res.add(this.rb);
        };
        if (right != NULL) {
            right.inorder(res);
        };
    };
    
    //-------------------------------------------------------------------------
    upper_segment() : vr_set_segment is {
        var lright := me.get_right();
        var lthis := me.get_this();
        var lleft := me.get_left();
        if (lright != NULL) {
            result = lright.upper_segment();
        } else if (lthis != NULL) {
            result = lthis;
        } else { // if (left != NULL) {
            result = lleft.upper_segment();
        }; // ! } else if (le...
    }; // upper_segment()...

    //-------------------------------------------------------------------------
    lower_segment() : vr_set_segment is {
        var lright := me.get_right();
        var lthis := me.get_this();
        var lleft := me.get_left();
        if (lleft != NULL) {
            result = lleft.lower_segment();
        } else if (lthis != NULL) {
            result = lthis;
        } else { // if (right != NULL) {
            result = lright.lower_segment();
        }; // ! } else if (th...
    }; // lower_segment()...
};

};
    
'>
