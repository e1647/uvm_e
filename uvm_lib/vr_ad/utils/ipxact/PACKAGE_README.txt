IPXACT to VR_AD 
Copyright (c) 2012 Cadence Design Systems, 
Inc. All rights reserved worldwide.
******************************************************************************
* Title: IPXACT to VR_AD
* Name: ipxact2vrad
* Version: 1.0
* Modified: August 2012
* Description:


Converts IP-XACT XML data into an e Memory and Register Model, based on the UVM vr_ad.


* Syntax:


   `sn_which.sh vr_ad/utils/ipxact/ipxact2vrad.pl`  -i <xml/spirit file> [-o <e regs file>] [-auto_prefix] [-user_prefix <prefix>] [-keep_case] [-regfilters <filter pattern>] [-no_test] [-debug] [-help]



  For example:

       `sn_which.sh vr_ad/`utils/ipxact/ipxact2vrad.pl  -i $MY_ENV/my_regs.spirit -o ./my_regs.e

  
  This command will create two files:

        - my_regs.e containing registers definitions, based on my_regs.spirit

        - test.e importing the my_regs.e, instantiating the top level vr_ad_map. 

          Load this file and issue Specman "gen" command, to browse the generated 
          memory and registers model.





Arguments:
----------

  -i	 <i file>        : Specify the input XML / Spirit file name

  -o                     : Specify the output e file.
			   Default : "generate_regs.e"

  -user_prefix <prefix>  : Add the required prefix to all generated register, memory, 
                           map and register files names.
                           Default: no prefix

  -auto_prefix <prefix>  : Add prefix to generated registers
                           each register name is prefixed by its container name.
                           Use this if you have namespace clashes between IP blocks define in same XML.
                           Default: no prefix

  -keep_case             : Preserve the case of the names 
                           Default: capitalize 

  -regfilter <regexp>    : Use <regexp> as a Perl pattern match to filter out registers.
                           Useful for some IPs with lots of reserved registers (e.g. DW).

  -no_test               : Do not create the sample test file

  -debug                 : Turn on the debugging printouts                 

  -help                  : Prints this message and exits.




Usage examples:
--------------  

      `sn_which.sh vr_ad/utils/ipxact/ipxact2vrad.pl`  -i $MY_ENV/xdmac.xml -regfilter 'addr'
  
           Will not create the registers that their name contain "addr"


      $VR_AD/utils/ipxact/ipxact2vrad.pl  -i $VR_AD/utils/ipxact/examples/xdmac.xml -o xdmac_regs.e -afile $VR_AD/utils/ipxact/examples/xdmac.access 

           Will override access policy of queue_submit to be RW, and of dma_transfer_target to RW1S




  $VR_AD/utils/ipxact/ipxact2vrad.pl  -i $VR_AD/utils/ipxact/examples/xdmac.xml -o xdmac_regs.e -afile $VR_AD/utils/ipxact/examples/xdmac.access     -keepcase   -debug



  $VR_AD/utils/ipxact/ipxact2vrad.pl  -i $VR_AD/utils/ipxact/examples/xdmac.xml -o xdmac_regs.e -afile $VR_AD/utils/ipxact/examples/xdmac.access     -prefix jojo


Reserved Fields:
----------------

IP-XACT allows the definition of registers where not every addressable bit is specified,
leaving holes in the register. For example, a 32-bit register may have only 1 bit defined.

ipxact2vrad.pl automatically detects unimplemented bit slices inside a register, and adds
reserved fields "reserved_1", "reserved_2" etc. This allows the user to constrain (thus access) 
the unimplemented bits of the register.



Filtering Registers:
--------------------

You may have an IP-XACT file that defines many reserved registers, one per unimplemented
address in your DUT. Usually this is not a problem, but you might wish to not generate
vr_ad reg_defs for these. In this case use the -regfilter switch to ipxact2vrad.pl.
The parameter to -regfilter is a string containing a Perl regular expression.

Examples:

  ipxact2vrad.pl -i foo.xml -regfilter 'R\d+'

    Will filter out any registers with names such as 'R0', 'R10', 'R1_2' etc.

  ipxact2vrad.pl -xml foo.xml -regfilter '[rR](reserved)\d+'

    Will filter out any registers with names such as 'R0', 'R10', 'R1_2' AND
    'r0', 'r10', 'Reserved0', 'reserved10' etc.



Access Overrides:
-----------------

The IP-XACT schema doesn't allow complex bit-field access types such as RW1C etc.
In order to avoid hacking the generated vr_ad file, you can specify overrides to
any named register field. The format of the access file is one register / field per
line, using the full instance name from the XML, and the vr_ad access type, e.g.
  xdmac/status/Done = RW1C

Comments in the file start with '#'.

For simplicity of implementation, only exact name matches are allowed, and are
case-sensitive. No warning is given for overrides that are not matched in the XML.



Name munging:
-------------

ipxact2vrad.pl follows vr_ad conventions and declares the types of the registers
using upper case names, thus a register named "DWC_otg" in the XML will be declared
as 'DWC_OTG' in the vr_ad file. If you prefer to preserve the original name, use
the -keepcase switch to ipxact2vrad.pl.

Should you encounter namespace clashes between IP blocks, e.g. DMA and UART both
have a "config" register, you can use the -prefix switch to ipxact2vrad.pl to prefix
each register name. 
 


Troubleshooting:
----------------

ipxact2vrad.pl assumes that you have some standard Perl modules installed on your machine:
  XML::libXML
Occasionally these are not installed, and ipxact2vrad.pl will fail to run.

If the XML::libXML module is not installed, please get your IT dept to help,
or download and install it from ww.CPAN.org. 


* To demo:
   `sn_which.sh vr_ad/utils/ipxact/demo.sh`

  The demo parses the example spirit file vr_ad/utils/ipxact/examples/ipxact_example.spirit, and 
  creates two files in local directory:
        - ipxact_example_regs.e containing registers definitions
        - test.e importing the ipxact_example_regs.e, instantiating the top level vr_ad_map

  It then runs Specman, loads the created files, generates the environment and open the register viewer.

  