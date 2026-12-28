Universal Verification Methodology
Copyright (c) 2016 Cadence Design Systems, 
Inc. All rights reserved worldwide.
******************************************************************************
* Title: UVM-Flow 
* Name: uvm_scbd
* Version: 0.1
* Modified: August 2016
* Description:

The package contains e open source code implementing a "flow" infrastructure.

   - Hubs, connecting consumers (monitors, trackers) and consumers (other monitors, checkers,...)
   - Flow checker


Note that if you are an IES or Specman user, you already have this  
package installed. We recommend using the installed versions, as the 
installation and path concerns are already resolved there.



* Documentation:

   The documentation of UVM is in IES documentation



* Installation:

   
    o If you are an IES or Specman user, you already have this  
      package installed.

    o If install the package stand alone

      1) Add the root of uvm_flow to SPECMAN_PATH

         for example, assuming you installed uvm_flow under "/tools" -

         % setenv SPECMAN_PATH ${SPECMAN_PATH}:/tools


   2) In the code, import the utilities top file:

       import uvm_flow/e/uvm_flow_top.e;


* To demo:

1. Install the uvm_flow package (see Installation)

     
2. In a suitable simulation directory, enter the following command:

   `sn_which.sh uvm_flow/demo.sh`
