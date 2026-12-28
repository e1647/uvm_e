
#!/bin/sh -f
#
# Script for running xbus demo
# 
#   demo.sh 
# =============================================================================

#----------------------------------------------------------------------
# Editable Section
#----------------------------------------------------------------------
package_name="XBus"

uvm_lib_path=`sn_which.sh xbus_e`
if [ -n "$uvm_lib_path" ]; then
   # uvm_lib is already in path
   echo ""
else
   # add uvm_lib to path
   echo "Adding UVM_LIB examples to specman path, for running the demo"
   SPECMAN_PATH=$UVM_LIB/uvm_examples:$SPECMAN_PATH
fi

package_path=`sn_which.sh xbus_e`
`sn_which.sh $package_path/demo.sh`

exit


