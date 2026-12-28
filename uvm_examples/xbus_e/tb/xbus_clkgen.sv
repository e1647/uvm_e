// SPDX-FileCopyrightText: e1647 contributors
// SPDX-License-Identifier: Apache-2.0
//
// Free-running clock for the example testbenches. Independent replacement for
// clkgen.v from the original package, which may not be redistributed.

`ifndef XBUS_CLKGEN__SV
`define XBUS_CLKGEN__SV

`timescale 1ns/1ns

module xbus_clkgen #(
   parameter int HALF_PERIOD = 5
) (
   output logic clk
);

   initial begin
      clk = 1'b0;
      forever #(HALF_PERIOD) clk = ~clk;
   end

endmodule : xbus_clkgen

`endif // XBUS_CLKGEN__SV
