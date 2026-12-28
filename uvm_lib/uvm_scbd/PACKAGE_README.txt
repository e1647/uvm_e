Universal Verification Methodology
Copyright (c) 2010 Cadence Design Systems, 
Inc. All rights reserved worldwide.
******************************************************************************
* Title: UVM-scbd 
* Name: uvm_scbd
* Version: UVM_SCBD_10_2
* Modified: May 2010
* Description:

The package contains e open source code implementing a scoreboard 
infrastructure, and usage examples.


Note that if you are an IES or Specman user, you already have this  
package installed. We recommend using the installed versions, as the 
installation and path concerns are already resolved there.



* Conversion from OVM

This first version of UVM Scoreboard is based on OVM Scoreboard. 

Converting OVM UVCs to UVM UVCs: Replace all "ovm" in the code, to "uvm".

You can use the conversion script supplied in UVM e package. 
This script replaces "ovm" with "uvm", in all e/txt/sh/vsif/irunargs/tcl files 
in current directory and all sub directories.

For running the script on another directory, pass the full path of that required 
directory.


For example:

  Converting local directory and all sub directories:

	     `sn_which.sh uvm_e`/OVM_e_UVM_e_Rename.pl 

  Converting /tool/packages and all subdirectories under it:

	     `sn_which.sh uvm_e`/OVM_e_UVM_e_Rename.pl -top_dir /tool/packages


* Documentation:

   The documentation of the UVM Scoreboard is in IES documentation

   Scripts opening the appropriate documentation are located in

      uvm_e/docs/uvm_scbd_ref.sh
      uvm_e/docs/uvm_e_scbd_guide.sh



* Installation:

   
    o If you are an IES or Specman user, you already have this  
      package installed.

    o If install the package stand alone

      1) Add the root of uvm_scbd to SPECMAN_PATH

         for example, assuming you installed uvm_scbd under "/tools" -

         % setenv SPECMAN_PATH ${SPECMAN_PATH}:/tools


   2) In the code, import the utilities top file:

       import uvm_scbd/e/uvm_scbd_top.e;


* To demo:

1. Install the uvm_scbd package (see Installation)

     
2. In a suitable simulation directory, enter the following command:

   `sn_which.sh uvm_scbd/demo.sh`
