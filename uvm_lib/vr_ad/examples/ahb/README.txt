                              README FILE
                             =============

This directory contains AHB related files.

The following examples are available:

1. vr_ad_ahb_template.e
   - Description: Template file for connecting the register package to 
     the AHB eVC.

2. vr_ad_ahb_sets.e
   - Description: Test example of how AHB sequences can use the address 
     management capability (sets) of the register package.

   - To run:
     % `sn_which.sh vr_ad/examples/ahb/run_ahb_example.sh` -p \
        "load vr_ad/examples/ahb/vr_ad_ahb_sets;trace seq log;test"

3. vr_ad_ahb_test.e
   - Description: Full test example that uses register package on top of
     the AHB eVC

   - To run:
     % `sn_which.sh vr_ad/examples/ahb/run_ahb_example.sh` -p \
        "load vr_ad/examples/ahb/vr_ad_ahb_test;trace seq log;test"

4. vr_ad_ahb_regs_and_sets.e
   - Description: Example of a virtual sequence that controls a register sequence
     and an AHB sequence.
  
   - To run:
     % `sn_which.sh vr_ad/examples/ahb/run_ahb_example.sh` -p \
        "load vr_ad/examples/ahb/vr_ad_ahb_regs_and_sets;trace seq log;test"