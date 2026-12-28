## UVC MSI mode checksum: 3044240889
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_vt_page_slice_patch.e

Title       : Vt page slice patch

Created     : 2006

Description : 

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

package vt;

type vt_slice_navigation_kind: [UNDEFINED, 
    FIRST, PREV, NEXT, LAST];
    
struct vt_page_body_slice like vt_struct {
    body: list of string;
};

extend vt_page {
    private m_body_slices: list of vt_page_body_slice;
    private m_curr_body_slice_num: int;
    
    init() is also {
        set_curr_body_slice_num(UNDEF);
    };
    
    set_html_body_slices(body_slices: list of vt_page_body_slice) is {
        if (body_slices.size() == 0) {
            error("Cannot set page body: empty list of body slices");
        };
        
        if (body_slices.size() == 1) {
            set_html_body(body_slices[0].body);
            
        } else {
            set_curr_body_slice(body_slices, 0);
        };
    };
    
    package set_curr_body_slice(
        body_slices: list of vt_page_body_slice, slice_num: int) is {
        
        SN_ASSERT(slice_num < body_slices.size());
            
        set_body_slices(body_slices);
        set_curr_body_slice_num(slice_num);
        
        var body: list of string;
        body.add(vt.HTML_NEWLINE);
        body.add(body_slices[slice_num].body);
        body.add(vt.HTML_NEWLINE);
        body.add(create_body_slice_panel(slice_num, body_slices.size()));
        set_html_body(body);
        //set_html_body(body_slices[slice_num].body);
    };
        
    navigate_body_slices(navigation_kind: vt_slice_navigation_kind) is {
        var all_slices:= get_body_slices();
        var max_slice_number:= all_slices.size() - 1;
        if (max_slice_number < 0) {
            return;
        };
        
        var curr_slice_num:= get_curr_body_slice_num();
        SN_ASSERT(curr_slice_num != UNDEF);
            
        var next_slice_number: int;
        
        // calc next slice number
        case (navigation_kind) {
            FIRST {
                if (curr_slice_num == 0) {
                    return;
                };
                next_slice_number = 0;
                
            };
            
            PREV {
                if (curr_slice_num == 0) {
                    return;
                };
                next_slice_number = curr_slice_num - 1;
            };
            
            NEXT {
                if (curr_slice_num == max_slice_number) {
                    return;
                };
                next_slice_number = curr_slice_num + 1;
            };
            
            LAST {
                if (curr_slice_num == max_slice_number) {
                    return;
                };
                next_slice_number = max_slice_number;
            };
            
        };
        
        // get next slice
        var new_page:= vr_ad_create_new_page_with_props();
        new_page.set_curr_body_slice(all_slices, next_slice_number);
        
        
        new_page.show();
    };
        
    // set and get of body_slices
    private set_body_slices(body_slices: list of vt_page_body_slice) is {
        m_body_slices = body_slices.copy();
    };
    
    private get_body_slices(): list of vt_page_body_slice is {
        result = m_body_slices;
    };

    // set and get of curr_body_slice_num
    private set_curr_body_slice_num(slice_num: int) is {
        m_curr_body_slice_num = slice_num;
    };
    private get_curr_body_slice_num(): int is {
        result = m_curr_body_slice_num;
    };
    
    private copy_page_global_props(old_page: vt_page) is {
        var old_symbol_names:= old_page.get_all_symbol_names();
        var old_symbol_values:= old_page.get_symbol_values(old_symbol_names);
        set_symbol_values(old_symbol_names, old_symbol_values);
        page_disabled_action_names = old_page.page_disabled_action_names.copy();
        set_title(old_page.get_title());
        set_window_kind(old_page.get_window_kind());
    };
    
    private vr_ad_create_new_page(): vt_page is {
        var tp:= rf_manager.get_exact_subtype_of_instance(me);
        SN_ASSERT(tp != NULL);
        if (tp is a rf_struct (st)) {
            var page:= st.make_new_instance();
            SN_ASSERT(page is a vt_page);
            result = page.as_a(vt_page);
            
        } else {
            SN_ASSERT(FALSE);
        };
    };
    
    private create_body_slice_panel(slice_num: int, slices_size: int): list of string is {
        var links: list of string;
        links.add(vt.lnk_command(append("%_page.navigate_body_slices(FIRST)"), "&lt;&lt; First"));
        links.add(vt.lnk_command(append("%_page.navigate_body_slices(PREV)"), "&lt; Prev"));
        links.add(vt.lnk_command(append("%_page.navigate_body_slices(NEXT)"), "Next &gt;"));
        links.add(vt.lnk_command(append("%_page.navigate_body_slices(LAST)"), "Last &gt;&gt;"));
        
        for each (lnk) in links {
            links[index] = str_replace(lnk, "<a ", "<a style=\"text-decoration:none;\" ");
        };
        
        
        result.add(appendf("<table border=1 width=100%% bgcolor=%s color=%s><tr><td align=left valign=middle><b>",
            vt.get_color_code(LIGHT_YELLOW), vt.get_color_code(DARK_BLUE)));
            
        result.add(vt.HTML_SPACE);
        result.add(appendf("Page Slice [%d/%d]: ", slice_num + 1, slices_size));
        result.add(vt.HTML_SPACE);
        
        for each (lnk) in links {
            if (index > 0) {
                result.add(vt.HTML_SPACE);
            };
            result.add(links[index]);
        };
        
        result.add("</b></td></tr></table>");
        
        
    };

    package vr_ad_create_new_page_with_props(): vt_page is {
        var new_page:= vr_ad_create_new_page();
        new_page.copy_page_global_props(me);
        
        result = new_page;
    };
    
};

'>
