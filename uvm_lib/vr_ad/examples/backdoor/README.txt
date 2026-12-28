                              README FILE
                             =============

This directory contains registers backdoor access related files.

The following examples are available:



1. vr_ad_split_reg.e
     - Description: Example of accessing registers whose fields have
       separate hdl paths.

     - To run:
       `sn_which.sh vr_ad`/examples/backdoor/run_split_reg_test.sh


2. vr_ad_mixed_backdoor.e
     - Description: Example of accessing mixed design registers.

     - To run:
       `sn_which.sh vr_ad`/examples/backdoor/run_mixed_backdoor_test.sh

3. vr_ad_reg_array_backdoor.e
     - Description: Example of accessing array of registers.

     - To run:
         %`sn_which.sh vr_ad`/examples/backdoor/run_reg_array_backdoor_test.sh


4. vr_ad_mask_backdoor.e

      - Description: Example of accessing with and without read/write mask

     - To run:
         %`sn_which.sh vr_ad`/examples/backdoor/run_mask_test.sh
