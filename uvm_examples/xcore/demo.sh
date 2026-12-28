#!/bin/sh
#
# Script for running xcore demo
# 
#   demo.sh [-test test_name]
# =============================================================================

#----------------------------------------------------------------------
# Editable Section
#----------------------------------------------------------------------
package_name="XCore"



package_path=`sn_which.sh xcore`
xcore_path=`sn_which.sh xcore` 
xbus_path=`sn_which.sh xbus_e`
xserial_path=`sn_which.sh xserial`
demo_file="virtual_seq_test.e"
vlg_hdl_files="$xcore_path/v/xcore_in_chan.v \
                $xcore_path/v/xcore_out_chan.v \
                $xcore_path/tb/xcore_no_ovl.v \
                $xcore_path/tb/tb_xcore.sv"
incdirs="-incdir $xserial_path/if -incdir $xserial_path/v \
-incdir $xbus_path/if -incdir $xbus_path/tb \
-incdir $xcore_path/if -incdir $xcore_path/tb"
#----------------------------------------------------------------------


usage() {
   echo "Usage: $script "
   echo "       $script -test test_name"
   echo "       $script -h[elp]"
}

script=`basename $0`

# =============================================================================
# Find package path
# =============================================================================
export package_path
if [ -n "$package_path" ]; then
   if [ -h $package_path ]; then  # Replace link name with dereference name
      package_path=`\ls -l $package_path | sed -e 's/ \+/ /g' | cut -d" " -f11`
   fi
else
   echo "$script: Package $package_name not found"
	exit 1
fi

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
while [ $# -gt 0 ]; do
   case `echo $1 | tr "[A-Z]" "[a-z]"` in
      -h|-help)
         usage
         exit 1
         ;;
      nc|modelsim|mti|vsim|vcs|xl)
			sim=$1
			;;
      -test)
		     demo_file="$2"
                        shift
                        ;;
      -mode)
                        run_mode=$2
                        shift
                        ;;
      esac
      shift       
done


 


hdl_files="$vlg_hdl_files"

echo ""  >> ./ncsim_run.tcl


if [ $run_mode = batch ]; then
    gui_flag=""
    echo "run"  >> ./ncsim_run.tcl
    echo "exit" >> ./ncsim_run.tcl 

fi

demo_file=`sn_which.sh $package_path/main_sve/tests/$demo_file`
 

 irun \
    $hdl_files  \
     $incdirs \
    $demo_file \
    -NBASYNC \
    -timescale 1ns/1ns -access rw \
    $gui_flag \
    $tcl_flag \
    -nosncomp \
    -input ./ncsim_run.tcl -linedebug \
    -defineall SPECMAN_INCLUDED -access rw

exit
 
