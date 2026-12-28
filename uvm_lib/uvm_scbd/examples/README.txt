In this directory reside example files for the UVM e scoreboard.
The provided examples are:


simple_in_order_test 
--------------------

    Point to point Scoreboard

    "DUT"                 : Receiving and transmitting packets.
		            Packets are transmitted by the DUT in first in 
                            first out order.

    simple_scbd.e         : Defining a scoreboard with add port and one 
                            match port, both of packet.

    simple_in_order_test.e: Instantiating the scoreboard, and connecting
			    its ports to the environment monitors ports.

			    Constraining the fake-DUT to imitate transmission
			    of 7 packets.

simple_ooo_test 
 --------------

    Point to point, out of order, Scoreboard

    "DUT"                 : Receiving and transmitting packets.
                            Packets are transmitted by the DUT in random order.
 
    simple_scbd.e         : Defining a scoreboard with add port and one 
                            match port, both of packet.

    simple_ooo_test.e     : Instantiating the scoreboard, and connecting
			    its ports to the environment monitors ports.

			    Out of Order configuration:
			    
			    Constrain the field scoreboard.global_ooo_depth 

			    This configures the scoreboard to allow out of 
			    order operation. Packets are not expected to
			    be transmitted in same order they were received.


frame_to_packet_test
--------------------
 
    Point to point, data transformation, Scoreboard

    "DUT"                  : Receiving frames, transmitting packets.
 
    frame_to_packet_scbd.e : Defining a scoreboard with an add port of frame,
                             and a match port of packet.

			     Extending the scoreboard predict method.
                             In this example the method name is 
			     frame_add_p_predict() - concatenation of port
			     name + "predict".

			     The method perform same data transformation 
			     the DUT performs - the created packet has same 
			     data as the data of the received frame, and a crc
			     field is calculated and added.

			     Extending the scoreboard reconstruct method.
                             In this example the method name is 
			     packet_match_p_reconstruct() - concatenation of 
			     port name + "reconstruct".

			     The reconstruct method removes the preamble field
			     from the packet, as this field does not have
			     to be checked by the scoreboard.

    frame_to_packet_test.e : Instantiating the scoreboard, and connecting
			     its ports to the environment monitors ports.

			      


many_to_many_in_order_test
--------------------------

    Many to many Scoreboard
 
    "DUT"                  : Receives cells and packets, and transmits cells 
                             and packets.
			     
			     Received packets: If data1 field is even, then 
                             the DUT fragments the packet to 2 cells and 
                             transmits the cells. 

			     Received cells: Cells are concatenated to packets.
			     If data field is odd, and not part of a 
                             cells-pair - transmit the cell as is.
 
    many_to_many_scbd.e    : Defining a scoreboard for the DUT -
                             It has two add ports - one of cell, one of packet.
                             It has two match ports - one of cell, one of 
                             packet.


			     Extending the scoreboard two predict methods.

			     packet_add_p_predict() - predicted result of 
			     incoming packets.


			     The method perform same data transformation 
			     the DUT performs:
				 
                              Packet add port:

				 Even data:
				      - Create a list of cells, and add them 
                                        to the scoreboard.

				      - Set predicted match port to be the cell
				        match port.

                                 Odd data:
				     - Add the packet to the scoreboard

				     - Set predicted match port to be the 
				        packet match port.


                              Cell add port:

			             - Even data indicating this cell is part 
				       of a packet. If its the first cell of 
				       the cells-pair - store its data for 
				       future use. If already has a stored
				       data from a previous cell -
				       
				          - Add this cell data to the stored 
					    data, create a packet, and add it 
				            to the scoreboard.

				          - Update predicted match port to be 
                                            the packet port. 

                                     - Odd data -
				       
					If having some stored data of previous 
					cell - add this cell to the stored 
                                        data, and add a packet to the 
                                        scoreboard.

					Else - if no stored data - add the cell
					to the scoreboard, and predict the 
                                        match port to be the cell match port.

			           

    frame_to_packet_test.e : Instantiating the scoreboard, and connecting
			     its ports to the environment monitors ports.


