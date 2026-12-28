
#!/bin/sh -f
#
# Script for running ipxcat to VR_AD demo
# 
# =============================================================================
vr_ad_path=`sn_which.sh vr_ad`

$vr_ad_path/utils/ipxact/ipxact2vrad.pl  -i $vr_ad_path/utils/ipxact/examples/ipxact_example.spirit  -o ./ipxact_example_regs.e -user_prefix DEMO

specman -gui -p "load ./test; gen; @$vr_ad_path/utils/ipxact/show_map.ecom" &