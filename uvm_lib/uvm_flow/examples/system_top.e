system_top.e
  
  Top file for the "system" environment - containing two modules
  
  
  For environment hierarchy see ex_system.e

  
<'
import uvm_flow/e/uvm_flow_top;
import ex_system;



extend sys {
    ex_sys : ex_sys is instance;
};
'>