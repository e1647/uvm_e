#!/bin/sh
#
# Script for running vr_ad demo
# 
#   demo.sh
# ==============================================================================

usage() {
   echo "Usage: $script "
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
   echo "$script: Package vr_ad not found"
	exit 1
fi

# ==============================================================================
# Default args
# ==============================================================================
sim=nc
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
      verilog|vhdl)
                        ;;
      *) # Consider all options from here as ment for run_sim.sh
                        run_sim_opts="$*"
                        break
      esac
	shift       
done

 

 

hdl_files="$package_path/examples/backdoor/reg_array.v"
demo_file=`sn_which.sh vr_ad/examples/backdoor/vr_ad_reg_array_backdoor.e`

irun -nosncomp $demo_file  $hdl_files -access +rwc -snprerun "test"

