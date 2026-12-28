library IEEE;
use IEEE.std_logic_1164.all;

entity top is
end top;
 
architecture rtl_code of top is
	signal        clock    :        std_logic := '0';
	signal        xor_in1  :        std_logic;
	signal        xor_in2  :        std_logic;
	signal        xor_out  :        std_logic;
        signal        r1       :        std_logic_VECTOR(31 downto 0);
        signal        r2       :        std_logic_VECTOR(31 downto 0);

        -- Verilog module
        component xor_component
           port(clk     :  in  std_logic;
                xor_in1 :  in  std_logic;
                xor_in2 :  in  std_logic;
                xor_out :  out std_logic
           );
        end component;
        for all: xor_component use entity work.vlg_module(v) ;
        
begin
        
        vrlg : xor_component port map (clock,xor_in1,xor_in2,xor_out);

	clock <= not clock after 20 ns;

end rtl_code;
