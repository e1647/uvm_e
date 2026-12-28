#!/bin/sh
#
# Script for running vr_ad demo
# 
#   demo.sh verilog|vhdl
# ==============================================================================

usage() {
   echo "Usage: $script"
   echo "       $script -h[elp]"
}

script=`basename $0`

# ==============================================================================
# Find package path
# ==============================================================================
package_path=`sn_which.sh vr_ad`
export package_path
if [ -n "$package_path" ]; then
   if [ -h $package_path ]; then  # Replace link name with dereference name
      package_path=`\ls -l $package_path | sed -e 's/ \+/ /g' | cut -d" " -f11`
   fi
else
   echo "$script: Package vr_xcore not found"
	exit 1
fi

# ==============================================================================
# Default args
# ==============================================================================
hdl=verilog

# ==============================================================================
# Get args
# ==============================================================================
while [ $# -gt 0 ]; do
   case `echo $1 | tr "[A-Z]" "[a-z]"` in
      -h|-help)
         usage
         exit 1
         ;;
      *) # Consider all options from here as ment for run_sim.sh
                        run_sim_opts="$*"
                        break
      esac
	shift       
done

demo_file=`sn_which.sh vr_ad/examples/backdoor/vr_ad_split_reg.e` 
hdl_files="$package_path/examples/backdoor/split_reg.v"

irun -nosncomp $demo_file  $hdl_files -access +rwc -snprerun "test"

 
