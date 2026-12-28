                              README FILE
                             =============

This directory contains example files for the vr_ad package.

Template files:
  1. vr_ad_config_template.e
     A config template file.
  2. vr_ad_reg_def_example.e
     Example of a register definitions file.
  3. vr_ad_reg_sequence_lib.e
     Example of creating register sequences.

Config Files:
  1. vr_ad_cbus_config.e
     Config file for using the register package on top of c_bus.
Test Files:
  1. vr_ad_mult_regs.e
        Test example demonstrating definition and access of multiple registers
        of the same kind inside a register file.
        To run: 
                % specview -p "load vr_ad/examples/vr_ad_mult_regs;test"

  2. vr_ad_indirect_access.e
        Test example demonstrating implementation of indirect accessing.
        To run: 
                % specview -p "load vr_ad/examples/vr_ad_indirect_access;test"

  3. vr_ad_space_management.e
        Test example demonstrating address management usage (sets).
        To run:
                % specview -p "load vr_ad/examples/vr_ad_space_management;test"

  4. vr_ad_xcore_test.e
        Test example demonstrating the vr_ad package running on top of the 
        golden eVCs.
        To run:
                % demo.sh

  5. vr_ad_side_effects.e
        Example of modeling register side effects. Clear a register upon writing 
        to another register.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_side_effects;test"

  6. vr_ad_side_effects_inter_regs.e
        Example of modeling register side effects. "Lock" registers upon 
        writing to another register.
        To run:
                %  `sn_which.sh vr_ad`/examples/run_side_effects_inter_regs.sh [spexim|mti|nc]

  7. vr_ad_reg_file_random_access.e
        Test example demonstrating writing a sequence for a random register 
        file access.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_reg_file_random_access;test"

  8. vr_ad_reg_cover.e
        Example of extending the register coverage model.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_reg_cover;test"

  9. vr_ad_module_evc_regs.e
        Example of a register model in a module eVC.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_module_evc_regs;test"

 10. vr_ad_mult_maps_on_bus.e
        Example of multiple address spaces on a single bus.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_mult_maps_on_bus;test"

 11. vr_ad_mult_module_evc.e
        Example of register files in multiple instances of module evc.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_mult_module_evc;test"

 12. vr_ad_twin_regs.e
        Example of modeling "twin registers", 2 registers at the same offset.
        To run:
                % specview -p "load vr_ad/examples/vr_ad_twin_regs;test"

  
Note: o AHB examples are located under the examples/ahb subdirectory. 
      o Backdoor examples are located under the examples/backdoor subdirectory. 
      o Memory examples are located under the examples/memory subdirectory.
