#!/bin/sh -f
#
# script for running vr_ad ml examples
#
# demo.sh -
#


#----------------------------------------------------------------------


usage() {
   echo "Usage: $script "
   echo "       $script SV_TOP|SV_DRIVER|SV_MONITOR"
   echo "       SV_TOP     : SV Checker calling vr_ad monitor"
   echo "                  : SV Sequencer calling vr_ad to perform read/write"
   echo "       SV_SEQER   : vr_ad sequences (in e) activate read/write implemented in SV "
   echo "       SV_MONITOR : SV monitor updates vr_ad model. To be Added"
   echo "       $script -h[elp]"
}

script=`basename $0`
package_path=`sn_which.sh vr_ad`
sv_file="sv_checker.sv"
e_file="env.e"
gui_flag="-gui"





# =============================================================================
# Get args
# =============================================================================
while [ "$#" -gt 0 ]; do
   case $1 in
      -h|-help)
         usage
         exit 1
         ;;

      SV_TOP)
         sv_file="sv_checker.sv"
        ;;
      SV_DRIVER)
         sv_file="sv_seqer.sv"
         e_file="vr_ad_calls_sv_test.e"
      ;;
      SV_MONITOR)
         sv_file="sv_monitor.sv"
         e_file="sv_monitor_test.e"
      ;;
      BATCH)
        gui_flag="";
      ;;
      clean)
        rm -rf INCA_libs/ cov_work/ 
    ;;      
      esac
	shift       
done



irun -snsv $gui_flag +rw -sncompargs -enable_DAC -incdir $package_path/misc -incdir  $package_path/examples/ml_ex $package_path/examples/ml_ex/$sv_file $package_path/examples/ml_ex/$e_file -uvmtop sv:test





