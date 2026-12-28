#!/bin/sh
#
# Script for running vr_ad demo
# This demo runs vr_ad_indirect_access.e example and does not require any simulator.


if [ $# = 0 ]
then
specview -p "load vr_ad/examples/vr_ad_indirect_access;trace seq;test" -p "show map 0 -win"
fi
 

# =============================================================================
# Get args ( for the run_file)
# =============================================================================
while [ $# -gt 0 ]; do
   case `echo $1 | tr "[A-Z]" "[a-z]"` in
      -h|-help)
         usage
         exit 1
         ;;
     
      -run)
                        run_file="$2"
			echo "my ecom is $2 ";
                        shift

specview -p "load vr_ad/examples/vr_ad_indirect_access;trace seq;test" -p "show map 0 -win" -p @$run_file

                        ;;
      *) # Consider all options from here as ment for run_sim.sh
                        run_sim_opts="$*"
                        break
      esac
	shift   

 
done




