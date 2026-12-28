`include "uvm_macros.svh"

  
typedef enum {
      VR_AD_READ  = 'b0000,
      VR_AD_WRITE = 'b0001
} vr_ad_direction;

typedef enum {
      VR_AD_FAIL            = 'b0000,  // General fail, don't know reason 
      VR_AD_ACCESS_OK       = 'b0001,  // OK
      VR_AD_BUS_ACCESS_FAIL = 'b0010,  // Error while read/write the bus 
      VR_AD_REG_NOT_FOUND   = 'b0011   // Reg path as provided by caller - not found 
} vr_ad_tlm_res;


class vr_ad_ml_request extends uvm_object;
   vr_ad_direction direction;
   int unsigned    address;
   string          name_path = "VR_AD_ROOT";
   int unsigned    size;
   byte            data[];


   `uvm_object_utils_begin(vr_ad_ml_request)   
     `uvm_field_enum(vr_ad_direction, direction, UVM_ALL_ON)
     `uvm_field_int(address, UVM_ALL_ON)
     `uvm_field_string(name_path, UVM_ALL_ON)
     `uvm_field_int(size, UVM_ALL_ON)
     `uvm_field_array_int(data, UVM_ALL_ON)
   `uvm_object_utils_end

endclass //vr_ad_ml_request

class vr_ad_ml_response extends uvm_object;
   int unsigned    size;
   byte            data[];
   vr_ad_tlm_res   res;
   

   `uvm_object_utils_begin(vr_ad_ml_response)   
     `uvm_field_int(size, UVM_ALL_ON)
     `uvm_field_array_int(data, UVM_ALL_ON)
     `uvm_field_enum(vr_ad_tlm_res, res, UVM_ALL_ON)
   `uvm_object_utils_end

endclass //vr_ad_ml_response


