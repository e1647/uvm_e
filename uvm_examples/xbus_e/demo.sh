
#!/bin/sh -f
#
# Script for running xbus demo
# 
#   demo.sh  
# =============================================================================


xbus_path=`sn_which.sh xbus_e`
export xbus_path
if [ -n "$xbus_path" ]; then
   # uvm_lib is already in path
   echo ""
else
   # add uvm examples lib to path
   echo "Adding UVM examples library to specman path, for running the demo"
   uvm_lib_path=`sn_which.sh uvm_e`
   SPECMAN_PATH=$uvm_lib_path/../uvm_examples:$SPECMAN_PATH
fi


demo_file="test_1.e" 
hdl_files="$xbus_path/tb/tb_xbus.sv "
evc_top="$xbus_path/examples/xbus_config.e "
nc_do_file="$xbus_path/examples/nc.i"    
incdirs="-incdir $xbus_path/tb -incdir $xbus_path/if -incdir $xbus_path/dut"
opts=" -timescale 1ns/1ns  +libext+.sv -y $xbus_path/tb -y $xbus_path/if   -nowarn  COVFHT   -nowarn  CVMPRO   -nowarn  COVDVL   -nowarn  COVDCL   -nowarn  CGDOGV   -nowarn  CGPIDF   -nowarn  BADPRF   -nowarn  CUVIHR "

target=SIM

#----------------------------------------------------------------------


usage() {
   echo "Usage: $script "
   echo "       $script [SIM|ACCEL_SIM|ACCEL_PXP] [-test test_name]"
   echo "       $script -h[elp]"
}

script=`basename $0`



# =============================================================================
# Default args
# =============================================================================
sim=nc
hdl=verilog
gui_flag="-gui"
run_mode=interactive
tcl_flag=""

# =============================================================================
# Get args
# =============================================================================
while [ "$#" -gt 0 ]; do
   case $1 in
      -h|-help)
         usage
         exit 1
         ;;

      SIM)
         target=SIM
        ;;
      ACCEL_SIM)
         target=ACCEL_SIM
         clib=$CLIBDIR/libuatba_dc.so
        ;;
      ACCEL_PXP)
         target=ACCEL_PXP
         clib=$CLIBDIR/libuatba.so
      ;;
      -test)
		        demo_file="$2"
                        shift
                        ;;
      -mode)
                        run_mode=$2
                        shift
                        ;;
      -run)
                        run_file="$2"
                        shift
                        ;;
      esac
	shift       
done


do_file="$nc_do_file"



if [ -n "$run_file" ]; then
   cat $do_file > sim_cmd.txt
   cat $run_file >> sim_cmd.txt 
   do_file="sim_cmd.txt"
fi



if [ $run_mode = batch ]; then
    gui_flag=""
    echo ""  >> ./ncsim_run.tcl
    echo "run"  >> ./ncsim_run.tcl
    echo "exit" >> ./ncsim_run.tcl 
    tcl_flag="-input ./ncsim_run.tcl"
fi


demo_file=`sn_which.sh $xbus_path/examples/$demo_file`


if [ $target = SIM ]; then    
  
 irun \
    $hdl_files  $incdirs $demo_file \
    -snsv -NBASYNC \
    -timescale 1ns/1ns -access +rw \
    $gui_flag   $tcl_flag  -nosncomp  \
    -defineall SPECMAN_INCLUDED \
    -linedebug 

   exit
fi


if [ $target = ACCEL_SIM ]; then  


# compile the verilog - TB and DUT

ncvlog -sv -define TBA_MODE $hdl_files $incdirs -define TBA_MODE

sn_compile.sh  -enable_DAC -shlib -exe   $xbus_path/examples/xbus_config.e -o xbus_top 

./xbus_top -c "write stubs -ncsv xbus_top.sv" 

ncvlog -sv ./xbus_top.sv 


ncelab xbus_evc_demo specman  -timescale 1ns/1ns   -afile $xbus_path/examples/access.txt 


SPECMAN_DLIB=./libsn_xbus_top.so
SPECMAN_PRE_COMMANDS="load $demo_file;test"

export SPECMAN_DLIB
export SPECMAN_PRE_COMMANDS

# Run
ncsim xbus_evc_demo -sv_lib libdpi.so -sv_lib libsn_xbus_top.so $gui_flag


exit
 
fi


if [ $target = ACCEL_PXP ]; then
   
   exit
fi

 
