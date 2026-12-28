                               debug/README
                               ============

This directory contains debugging aids, that can be used when debugging 
code that is using the uvm_scoreboard.



  - uvm_scbd_indago_probe_opts
 
     Option file that can be used when probing a test, collecting Indago 
     Data Base. This option file filters out many methods that are uvm_scoreboard 
     internals, and most likely - not of interest in your debug process.

     You can also choose which of the options in the file you want - 
     and copy & paste from it.

     Usage example:

       (UVM_LIB defined to installation of uvm_lib)

       irun  $UVM_LIB/uvm_scbd/examples/error_test.e  -sncompargs -enable_DAC -snprerun "ida_probe -flow -log -f=$UVM_LIB/uvm_scbd/utils/debug/uvm_scbd_indago_probe_opts;test;indago"
      
       The test executes, and Indago is being launched, showing the first reported
       DUT error - UVM_SCBD_ERR_ITEM_MISPLACED.

       You can now debug, trace the source of the failure. 

       First - see how the ADD item and the MATCH item - 
       failed_item.associated_struct and current_match_item.associated_struct - 
       got their values.

       Using RCA you can trace back to their creation. But you can save some time - 
       you know they were added to the scoreboard by writing to the add/match ports.
	

       To go directly to the piece of code where the items were written to the scoreboard -

          1 Open the Variables pane. 
          2 Right click on the item you are interested in - failed_item.associated_struct 
            or current_match_item.associated_struct
	    - choose "explore"
          3 Click the left-arrow next to one of the struct's fields. This will bring you 
            to the last time this field was modified, before it was written to the scoreboard's 
	    port.



       You also view the changes of the Scoreboard database (the all_items) in a Time Table - 

          1 Open the Variables pane. 
          2 Expand "me"
	  3 Right click on the all_items
	    - choose "Show Assignments"

          Now you see how the all_items was changed throughout the run. Clicking the arrow next to the 
	  value brings the source code were change was being made.

    


