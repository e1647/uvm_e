/*----------------------------------------------------------    
File name   : ex_mto_top.e
Title       : Top file 
Project     : many to one layering example
Created     : 2007
Description : Imports the required files.
Notes       : This is one of four layering examples: One to one, 
            : One to many, Many to one and Many to many
----------------------------------------------------------    
Copyright (c) 2007 Cadence Design Systems, Inc. 
All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME 
----------------------------------------------------------*/ 

 

<'

#ifdef SPECMAN_FULL_VERSION_08_20_001 {
  import uvm_lib/e/uvm_e_top.e;
};

#ifndef SPECMAN_FULL_VERSION_08_20_001 {
  import uvm_e/e/uvm_e_top.e;
};





import ex_mto_base.e;
import ex_mto_ll_pkt_env.e;
import ex_mto_ul_pkt_env.e;
import ex_mto_system_env.e;
import ex_mto_ul_pkt_seq_lib.e;
import ex_mto_ll_pkt_seq_lib.e;

import ex_mto_system_seq_lib.e;
'>
