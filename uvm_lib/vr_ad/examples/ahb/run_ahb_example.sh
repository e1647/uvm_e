 #!/bin/sh
#
# Script for running vr_ad demo
# 
#   demo.sh mti|vcs|nc[sim]|xl|xsim verilog|vhdl
# ==============================================================================

usage() {
   echo "Usage: $script mti|vcs|nc[sim]|xl|xsim verilog|vhdl"
   echo "       $script -h[elp]"
}

script=`basename $0`

# ==============================================================================
# Find package path
# ==============================================================================
package_path=`sn_which.sh vr_ad`
ahb_path=`sn_which.sh vr_ahb`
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
      modelsim|mti|vsim|nc|vcs|xl|xsim)
			sim=$1
                        hdl=verilog
			;;
      verilog|vhdl)
                        hdl=$1
                        ;;
      -p)
                        pre_commands="$2"
                        shift
                        ;;
      -batch)
                        run_mode=batch
                        shift
                        ;;
      *) # Consider all options from here as ment for run_sim.sh
                        run_sim_opts="$*"
                        break
      esac
        shift       
done

simi=`echo $sim | tr "[A-Z]" "[a-z]"`
case $simi in
	modelsim|mti|vsim)
		do_file="$ahb_path/examples/sv.do"
		;;
esac

if [ $hdl = verilog ]; then
    hdl_files="$ahb_path/examples/e/shared_verilog/slave_mux.v \
               $ahb_path/examples/e/shared_verilog/master_mux.v \
               $ahb_path/examples/e/shared_verilog/ahb_slave.v \
               $ahb_path/examples/e/slave_dut/slave_dut_top.v \
               $ahb_path/examples/e/slave_dut/slave_dut_env.v"
else 
    hdl_files="$ahb_path/examples/e/slave_dut/*.vhd"
fi
echo $pre_commands
if [ $sim == nc ]; then
    irun  $hdl_files vr_ahb/examples/e/slave_dut/vr_ahb_slave_dut_config.e -snprerun "$pre_commands" -nosncomp -gui -access +rw
else
`sn_which.sh scripts/run_sim.sh` \
	-sim $sim \
	-hdl $hdl \
        -hdl_files "$hdl_files" \
	-hdl_top slave_dut_top \
        -ve_files "vr_ahb/examples/e/slave_dut/vr_ahb_slave_dut_config.e" \
	-pre "$pre_commands"
 fi    

