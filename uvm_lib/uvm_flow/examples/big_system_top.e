big_system_top.e
  
  Top file for the "system" environment - containing two modules
  
  
  For environment hierarchy see ex_big_system.e
  
<'
import ex_big_system;

extend sys {
    ex_big_system : ex_big_system is instance;
};   
  
'>    


