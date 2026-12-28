#!/bin/sh
#
# Script for running vr_ad demo
# 
#   demo.sh mti|vcs|nc[sim]|xl|xsim verilog|vhdl
# ==============================================================================
#----------------------------------------------------------------------
# Editable Section
#----------------------------------------------------------------------
package_name="Registers"
package_path=`sn_which.sh vr_ad`
demo_file="vr_ad/examples/vr_ad_side_effects_inter_regs.e"
vlg_hdl_files="$package_path/examples/backdoor/mem.v"
vtop="top"
#----------------------------------------------------------------------



usage() {
   echo "Usage: $script verilog|vhdl"
   echo "       $script -h[elp]"
}

script=`basename $0`

# ==============================================================================
# Find package path
# ==============================================================================
export package_path
if [ -n "$package_path" ]; then
   if [ -h $package_path ]; then  # Replace link name with dereference name
      package_path=`\ls -l $package_path | sed -e 's/ \+/ /g' | cut -d" " -f11`
   fi
else
   echo "$script: Package $package_name  not found"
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
      verilog|vhdl)
                        hdl=$1
                        ;;
      *) # Consider all options from here as ment for run_sim.sh
                        run_sim_opts="$*"
                        break
      esac
	shift       
done

#pre_commands="trace seq log;test;$pre_commands"

if [ $hdl = verilog ]; then
    hdl_files="$vlg_hdl_files"
else
    hdl_files="$vhd_hdl_files $hdl_files"
fi

demo_file=`sn_which.sh $demo_file`
echo "$demo_file"
 
irun -nosncomp $demo_file  $hdl_files -access +rwc -snprerun "trace seq log;test"

