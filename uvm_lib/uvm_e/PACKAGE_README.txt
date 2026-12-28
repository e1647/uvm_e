Universal Verification Methodology
Copyright (c) 2010 Cadence Design Systems, 
Inc. All rights reserved worldwide.
******************************************************************************
* Title: UVM-e 
* Name: uvm_e
* Version: 1.1
* Modified: August 2011
* Description:

The package contains e open source class library and usage examples.
The e utilities can be loaded on top of any e simulator (IEEE 1647).

Additional examples are delivered in uvm_ex_lib in the verification kit.


Note that if you are an IES or Specman user, you already have this library 
files installed. We recommend using the installed versions, as the 
installation and path concerns are already resolved there.

* Conversion from OVM

This first version of UVM e is based on OVM e. 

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

   The documentation for all of the above is in IES documentation.

   Scripts opening the appropriate documentation are located in

      uvm_e/docs/uvm_e_ref.sh
      uvm_e/docs/uvm_e_user_guide.sh

* Installation:


   1) Add uvm_lib to SPECMAN_PATH

      % setenv SPECMAN_PATH ${SPECMAN_PATH}:<root dir>/uvm_ml/uvm_lib

      for example, assuming you installed uvm_ml under "/tools" -

      % setenv SPECMAN_PATH ${SPECMAN_PATH}:/tools/uvm_ml/uvm_lib

   2) In the code, import the utilities top file:

       import uvm_e/e/uvm_e_top.e;

* To demo:

     
1. In a suitable simulation directory, enter the following command:

   `sn_which.sh uvm_e/demo.sh`


2. Issue the simulator's "run" command to run the test.

