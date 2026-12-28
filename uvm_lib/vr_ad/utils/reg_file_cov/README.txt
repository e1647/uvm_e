                   REGISTER FILE COVERAGE TOOL README

________________________________________________________________________________
GENERAL

This tool creates a coverage definitions file for all register files in the 
verification environment. Each register file is sampled separately using 
per-instance. The register file contains all coverage definitions for all of 
its registers.

For example, if you have the following definitions:

     reg_def  EX_ADDR EX_FILE 0 { 
         reg_fld resv  : uint(bits:1) : RW : 0;
         reg_fld faddr : uint(bits:7) : RW : 0: cov;
     };

     extend sys {
        reg_file : EX_FILE;
     };

The tool creates a coverage definitions file as follows:

     extend vr_ad_reg_file_inst_name : [SYS__REG_FILE];
     extend SYS__REG_FILE vr_ad_reg_file {
         cover reg_access (inst_name == SYS__REG_FILE) is also {
             item ex_addr__faddr : uint (bits: 7) =
                           cur_reg.as_a(EX_ADDR vr_ad_reg).faddr;
             cross direction, ex_addr__faddr using name = ex_addr____faddr;
         };
     };

NOTES:
  o The e path of the register file is used for creating "per-instance" 
    coverage definitions.
  o Coverage item names are a concatenation of the register name and the 
    coverage item name.
  o In case of a list of registers, each element in the list is identified by 
    an index.
  o All coverage items are automatically crossed with the direction of the 
    access.

________________________________________________________________________________
RUNNING THE TOOL

To run the tool:

1. Create the coverage definitions file: 
      a. Load your verification environment.
      b. Load vr_ad/utils/reg_file_cov/vr_ad_cov_tool.e.
      c. Generate the environment.
      d. Call vr_ad_create_reg_files_cov("<FILE-NAME>").
   For example:
      % specman -c "load vr_ad/examples/vr_ad_reg_cover" \
              -c "load vr_ad/utils/reg_file_cov/vr_ad_cov_tool;gen" \
              -c 'vr_ad_create_reg_files_cov("reg_files_cover_defs.e")'
   
   NOTE: This phase can also be done when creating the stub file,
         by replacing the above "gen" command with "write stub ...".
    
2. Load the created file with all of your e files.
   For example:
      % specview -p "load vr_ad/examples/vr_ad_reg_cover" \
              -p "load reg_files_cover_defs.e;test;sh cov -win"
