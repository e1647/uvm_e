                               debug/README
                               ============

This directory contains debugging aids, that can be used when debugging code
that is using the VR_AD.



  - vr_ad_indago_probe_opts
 
     Option file that can be used when probing a test, collecting Indago 
     Data Base.  This option file filters out many methods that are vr_ad 
     internals, and usually - not of interest in your debug process.


     You can also choose which of the options in the file you want - 
     and copy&paste from it.

     Usage example:
       (VR_AD_DBG defined to vr_ad/utils/debug)

       irun $VR_AD_DBG/my_dut.v $VR_AD_DBG/my_test.e -sncompargs -enable_DAC -snprerun "ida_probe -flow -log -f=$VR_AD_DBG/vr_ad_indago_probe_opts;test;indago"

       The test executes, and Indago is being launched, showing the DUT error reporting
       of a mismatch in the compare.

       Using RCA, we can see that the cause of the failure is the FALSE value of 
       read_data_match_shadow, which is a result of comparing read_data and ref_data.

       We recommend starting with looking at the two values being compared - the data read
       from the bus (bus_data, read_data), and the current value of the register in the 
       shadow model (ref_data). 

       If one of them "seems suspicious" - trace its origin.

       Debugging the value of the register in the shadow model":

           View the Variables, and expand "me" (- the register that is being checked). 
	   Search for the fields defined by the verification environment (ignore the pre 
	   defined fields, such as "backdoor_auto_update or "in_model"). In the example - 
	   the field is  named "data". 
	   Clicking the left arrow next to this field - brings up the code in which this
	   field was last assigned. Using the Source Debugger, you can now trace back to the
	   code that updated the register, the code that called update(). In our example, 
	   we can see that update() was called from vr_ad_execute_op().

           If the current value of the register is correct, but still - ref_data value is
           not as expected - using the Calls Stack, trace the assignment of this value.
           Perhaps the errored data is a result of a wrong masking.

	   If you are familiar with the flow, and know that registers updates are reported with
	   "Write ..." messages - you can also view the SmartLog, search for messages of Write
           to the register address. 
	   Clicking on the message brings up the source code, showing the relevant execution of 
	   the update() method.

       Debugging the data read from the bus:


           The read_data value was given by method caller. Open the Call Stack, and look for 
	   the method listed right below "compare_and_update() - this is the method 
           that passed the data it read from the bus. Now you can trace how it got the data.
           In the example - using RCA, we can see the value - named 'result' - was assigned
           by reading the DUT signal.

      
      
       



