/*-------------------------------------------------------------------------  
File name   : ex_type_constraint.e 
Title       : Type Constraint example
Project     : UVM-e 
Created     : 2009
Description : This file demonstrates usage of type constraint.
            : By constraining the type of the cell field using 
            : "keep type", you can access members defined in the
            : sub type without the requirement of using "as_a".
            : You can try and remove "type" from the "keep type"
            : constraint, make it a regular constraint, and see how it
            : effects the run.
Notes       : 
--------------------------------------------------------------------------- 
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
-------------------------------------------------------------------------*/ 

<'
extend sys {
    packets : list of packet;
    keep for each in packets {
        it.num == index;
    };
};

type packet_kind_t : [CONTROL, DATA];
type header_kind_t : [AOP, COP];

struct packet {
    num    : int;
    kind   : packet_kind_t;
    header : header;
    
    keep header.num == num;
    
    when CONTROL packet {
        keep type header is a AOP header;
        run() is also {
            header.AOP_info();
        };
    };
    when DATA packet {
        keep type header is a COP header;
    };
};

struct header {
    const kind : header_kind_t;
    num        : int;
    
    when AOP header {
        AOP_info() is {
            message(LOW, "I am num ", num, ", AOP header and my info is ... ");
        };
    };
};
'>
