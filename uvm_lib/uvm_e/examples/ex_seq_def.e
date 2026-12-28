//----------------------------------------------------------------------
//   Copyright 2008-2009 Cadence Design Systems, Inc.
//   All Rights Reserved Worldwide
//
//   Licensed under the Apache License, Version 2.0 (the
//   "License"); you may not use this file except in
//   compliance with the License.  You may obtain a copy of
//   the License at
//
//       http://www.apache.org/licenses/LICENSE-2.0
//
//   Unless required by applicable law or agreed to in
//   writing, software distributed under the License is
//   distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
//   CONDITIONS OF ANY KIND, either express or implied.  See
//   the License for the specific language governing
//   permissions and limitations under the License.
//----------------------------------------------------------------------


<'
import uvm_e/e/uvm_e_top;


struct packet like any_sequence_item {
    address : uint (bits : 32);
    size    : uint;
      keep soft size in [1..16];
};

sequence packet_sequence using item = packet, created_driver = packet_driver_u;

extend packet_driver_u {
    event clock is only cycle @sys.any;
    bfm : packet_bfm_u is instance;
       keep bfm.driver == me;

    get_fifo_size(): uint is {
        // fake it, no real DUT connected
        gen result keeping {it <= 16; it >= 1};
    };
};


unit packet_bfm_u like uvm_bfm {
    driver : packet_driver_u;
    main_loop() @driver.clock is {
        var packet;
        while TRUE {
            packet = driver.get_next_item();
            message(LOW, "Got packet to address ", packet.address);
            emit driver.item_done;
        };
    };
    run() is also {start main_loop()};
};
unit env_u like uvm_env {
    driver : packet_driver_u is instance;
};


extend sys {
    env : env_u is instance;
};
'>
