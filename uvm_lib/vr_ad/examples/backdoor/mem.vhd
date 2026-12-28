
     // top.vhd 
     library IEEE; use IEEE.std_logic_1164.all; 
      
     package memory is 
         type mem_data is array (100 downto 0) of \ 
             BIT_VECTOR(7 downto 0); 
     end memory; 
      
     use work.memory.all; 
     use std.textio.all; 
     library IEEE; use IEEE.std_logic_1164.all; 
      
     entity top is 
     end top; 
      
     architecture top of top is 
         signal clk : std_logic := '0'; 
         signal wen : std_logic := '1'; 
         signal sram  : mem_data; 
      
         component SPECMAN_REFERENCE 
         end component; 
         for all: SPECMAN_REFERENCE use entity  
             work.SPECMAN_REFERENCE(arch); 
      
     begin  -- top 
         SN_INST: SPECMAN_REFERENCE; 
      
         main : process 
      
         begin  -- process main 
             clk <= '0'; 
             wait for 50 ns; 
             clk <= '1'; 
             wait for 50 ns; 
         end process main; 
     end top; 
