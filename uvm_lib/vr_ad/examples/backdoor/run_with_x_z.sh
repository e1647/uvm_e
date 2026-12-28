#!/bin/sh
package_path=`sn_which.sh vr_ad`

irun -nosncomp $package_path/examples/backdoor/vr_ad_backdoor_with_x_z.e $package_path/examples/backdoor/x_z_mixed.v $package_path/examples/backdoor/x_z_mixed.vhd -top top -access +rwc
