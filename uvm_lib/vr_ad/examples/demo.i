$profon;
$fsdbDumpvars;

$sn("p system(\"nWave -serverPort 11060 -ssr ${reg_package}/examples/demo.rc &\")");
$sn("set wave -mode=interactive -port=11060 -timeout=60 novas");

