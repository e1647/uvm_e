#! /bin/sh 


# Compile VHDL files (Specman stub file and the DUT)
package_path=`sn_which.sh vr_ad`
demo_file="$package_path/examples/backdoor/vr_ad_mixed_backdoor.e"
hdl_files="$package_path/examples/backdoor/mixed.v $package_path/examples/backdoor/mixed.vhd"

irun -nosncomp $demo_file  $hdl_files -top top -access +rwc -snprerun "test"

