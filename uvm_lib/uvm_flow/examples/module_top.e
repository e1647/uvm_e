module_top.e
  
  Top file for the smallest environment - containing just env1
  
  
  For environment hierarchy see ex_env1.e


<'
import ex_env1;



extend sys {
    m1_env     : env1 is instance;
};
'>
