## UVC MSI mode checksum: 4128169351
uvm_e_api_uvm_e_exten.e
  
  UVM e (part of open source) package extensions to the uvm e api
  
<'
import uvm_e/e/uvm_e_top;



extend sn_uvm_simvision_interface {
    
    //
    // Type dfefined in uvm_e:
    //
    init_base_types() is also {
        base_config         = rf_manager.get_struct_by_name("uvm_env_config").unsafe();
        base_uvm_base       = rf_manager.get_struct_by_name("uvm_base_unit").unsafe();
        base_phase_manager  = rf_manager.get_struct_by_name("tf_domain_manager").unsafe();
    };
      
    is_a_uvm_base_type(rfs : rf_struct) : bool is also {
        if rfs.is_contained_in(base_config) {result = TRUE};  // uvm_config
        if rfs.is_contained_in(base_uvm_base) {result = TRUE}; // any uvm
        if is_a_uvm_top_type(rfs ) {result = TRUE};            // uvm env / any env
    };
    is_a_uvm_phase_manager_type(rfs  : rf_struct) : bool is also {
        if rfs.is_contained_in(base_phase_manager) {result = TRUE};  
    };
    
    
    
    uvm_get_property_string(property : epi_uvm_str_property, handle : int) : string is also {
      
        if property == epi_uvm_prop_phasing_domain or
           property == epi_uvm_prop_phase_name{
           
            var h_type := rf_manager.get_exact_subtype_of_instance(handles[handle].item);
            if h_type.get_field("tf_domain") != NULL {
                // item's domain
                var dt : tf_domain_t = h_type.get_field("tf_domain").get_value_unsafe(handles[handle].item).unsafe();
                
                if property == epi_uvm_prop_phasing_domain {
                    result = append(dt);
                };
                if property == epi_uvm_prop_phase_name {
                    var phase := sys.tf_get_domain_mgr_of(dt).get_current_phase();
                    result = append(phase);
                };
            };
        };
    };
};

'>
