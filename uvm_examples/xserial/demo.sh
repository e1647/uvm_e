
#!/bin/sh -v
#
# Script for running xserial demo
# 
#   demo.sh  verilog
# =============================================================================

#----------------------------------------------------------------------
# Editable Section
#----------------------------------------------------------------------
package_name="XSerial"

uvm_lib_path=`sn_which.sh xserial`
if [ -n "$uvm_lib_path" ]; then
   # uvm_lib is already in path
   echo ""
else
   echo "Adding UVM examples library to specman path, for running the demo"
    uvm_lib_path=`sn_which.sh uvm_e`
   SPECMAN_PATH=$uvm_lib_path/uvm_example:$SPECMAN_PATH
   export SPECMAN_PATH
fi

package_path=`sn_which.sh xserial`
xserial_path=`sn_which.sh xserial`
demo_file="test_1.e"
vlg_hdl_files="$xserial_path/v/tb_xserial.sv"
incdirs="-incdir $xserial_path/if -incdir $xserial_path/v"
vtop="xserial_evc_demo"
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
   echo "$script: Package $package_name  not found"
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
      modelsim|mti|vsim|nc|vcs|xl )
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


if [ $run_mode = batch ]; then
    gui_flag=""
    echo "run"  >> ./ncsim_run.tcl
    echo "exit" >> ./ncsim_run.tcl 

fi

demo_file=`sn_which.sh $package_path/examples/$demo_file`

 irun \
    $hdl_files \
    $incdirs \
    $demo_file \
    -snsv -NBASYNC \
    -timescale 1ns/1ns -access +rw \
    $gui_flag \
    $tcl_flag \
    -nosncomp \
    -defineall SPECMAN_INCLUDED 


exit
