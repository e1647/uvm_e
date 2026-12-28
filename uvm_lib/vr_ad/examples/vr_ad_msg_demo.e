~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_msg_demo.e

Title       : VR_AD messages configuration

Created     : 2015

Description : Demonstrating the various ways to configure VR_AD messages
               
                - message_manager api
                - set message command
                - trace vr_ad
                - vr_ad remove
                - vr_ad add
  
Notes       :
--------------------------------------------------------------------------- 

  
  DemoSome activities, to mdoestrate how the various Messaging Controls effect what we see


<'

import vr_ad/e/vr_ad_top;

extend vr_ad_map_kind : [TEST];

extend vr_ad_reg_file_kind : [TEST_REG];

extend TEST_REG vr_ad_reg_file {
  keep size == 400;
  keep addressing_width_in_bytes == 4;
  keep packing_mode == packing.high;
};


reg_def TEST_R0 TEST_REG 0x0 {
    reg_fld data1 : uint (bits : 8) : RW : 0;
    reg_fld data2 : uint (bits : 8) : RW : 0;
};




unit env {
    map      : TEST vr_ad_map;
    reg_file : TEST_REG vr_ad_reg_file;
    mem      : vr_ad_mem;
    
    keep mem.size == 1000;
    
    post_generate() is also {
        map.add_with_offset(0x0,    mem);
        map.add_with_offset(0x1000, reg_file);
        reg_file.reset();
        set_config( print, radix, hex);
    };
    
    play_with_msgs() @sys.any is {
        raise_objection(TEST_DONE);

        // new messaging, SDMs. In the future, this wll become the default messaging
        global.uvm_vr_ad_use_sdm_msg(TRUE);
        
        
        out("\n======== Default vr_ad messaging - verbosity is NONE  \n");
         
        wait @sys.series_done;        
    
        
        out("\n======== Enable MEDIUM vr_ad messages - using set_screen_messages()");
        out("======== Expecting to see Register messages (they are MEDIUM),");
        out("======== and no memory messages (they are HIGH).\n");
        out(">>>>>>>> message_manager.set_screen_messages(sys, VR_AD_MSG, MEDIUM); \n");
        
        
        // set messages under sys, with tag VR_AD_MSG                
        message_manager.set_screen_messages(sys, VR_AD_MSG, MEDIUM);
        wait @sys.series_done;        
                                                       
        out("\n======== Enable FULL vr_ad messages - using set message command "); 
        out("======== Expecting to see Register and Memory messages.\n");
        out(">>>>>>>>  specman(\"set message sys -tag=VR_AD_MSG FULL\") \n");
        // set messages under sys, with tag VR_AD_MSG                
        specman("set message sys -tag=VR_AD_MSG FULL");
        wait @sys.series_done;        

       
        out("\n======= Disable vr_ad messages - executing the command \"trace vr_ad off\"");
        out("\n>>>>>>> trace vr_ad off \n");
        specman("trace vr_ad off");
        wait @sys.series_done;        
        
        
        out("\n======= Full vr_ad messages - executing the trace command "); 
        out("\n>>>>>>> trace vr_ad FULL       \n");
        specman("trace vr_ad FULL");
        wait @sys.series_done;        

        
       
        out("\n====== Disable write messages, executing the remove command ");
        out("\n>>>>>> vr_ad remove write messages   \n");
        specman("vr_ad remove write messages");
        wait @sys.series_done;        
        
        out("\n===== Disable read messages, executing the remove command  ");
        out("\n>>>>> vr_ad remove read messages   \n");
        specman("vr_ad remove read messages");        
        wait @sys.series_done;        
        
        out("\n====== Disable compare messages, using vr_ad_manager.control_messages() ");
        out("\n>>>>>> global.vr_ad_manager.control_messages(\"remove\", \"compare\" ) \n");
        global.vr_ad_manager.control_messages("remove", "compare" );
       
        wait @sys.series_done;        

        out("\n===== Enable read/write message, using vr_ad_manager.control_messages() ");
        out("\n>>>>> global.vr_ad_manager.control_messages(\"add\", \"read\" )   ");
        out(">>>>> global.vr_ad_manager.control_messages(\"add\", \"write\" ) \n");
        global.vr_ad_manager.control_messages("add", "read" );
        global.vr_ad_manager.control_messages("add", "write" );
        wait @sys.series_done;        
       
        
        wait [10] * cycle;        
        drop_objection(TEST_DONE);
    };
    run() is also {
        start play_with_msgs();
    };
    
};


// Some "noise", read/write so message will be printed
extend sys {
    env : env is instance;
    event series_done;
    
    read_write() @any is {
        var a : list of byte;
        
        while TRUE  {
            wait [5] * cycle;
            out("--- now will update memory");
            env.map.update(0, {0xaa;0xaa}, {});
            wait [5] * cycle;
            out("--- now will fetch memory");
            a = env.map.fetch(0, 4);
            wait [5] * cycle;
            out("--- now will compare and update memory");
            compute env.map.compare_and_update(0x0, {0xaa;0xaa});  
            wait [5] * cycle;
            out("--- now will update register");
            env.map.update(0x1000, {0xaa;0xaa}, {});
            wait [5] * cycle;
            out("--- now will fetch register");
            a = env.map.fetch(0x1000, 4 );
            wait [5] * cycle;
            out("--- now will compare and update register");
            compute env.map.compare_and_update(0x1000, {0xaa;0xaa});  
            emit series_done;
        };
        
    };
    
    run() is also {
        start read_write();
    };
};
'>
