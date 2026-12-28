_add_menu main footer right grey60 Black SPECMAN sn
quietly WaveActivateNextPane {} 0
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_req_master_0
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_gnt_master_0
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_clock
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_reset
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_start
add wave -noupdate -format Literal -radix hexadecimal /xsoc_tb/xbus_addr
add wave -noupdate -format Literal -radix hexadecimal /xsoc_tb/xbus_size
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_read
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_write
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_bip
add wave -noupdate -format Literal -radix hexadecimal /xsoc_tb/xbus_data
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_wait
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xbus_error
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_tx_clock
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_a_rx_clock
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_b_rx_clock
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_a_rx_data
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_a_tx_data
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_b_rx_data
add wave -noupdate -format Logic -radix hexadecimal /xsoc_tb/xserial_b_tx_data
add wave -noupdate -format Literal -radix hexadecimal /xsoc_tb/base_addr
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {0 ns}
WaveRestoreZoom {0 ns} {1 us}
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0

