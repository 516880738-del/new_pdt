
module asmi (
	addr,
	bulk_erase,
	busy,
	clkin,
	data_valid,
	datain,
	dataout,
	epcs_id,
	illegal_erase,
	illegal_write,
	rden,
	rdid_out,
	read,
	read_address,
	read_rdid,
	read_sid,
	read_status,
	reset,
	sector_erase,
	status_out,
	wren,
	write);	

	input	[23:0]	addr;
	input		bulk_erase;
	output		busy;
	input		clkin;
	output		data_valid;
	input	[7:0]	datain;
	output	[7:0]	dataout;
	output	[7:0]	epcs_id;
	output		illegal_erase;
	output		illegal_write;
	input		rden;
	output	[7:0]	rdid_out;
	input		read;
	output	[23:0]	read_address;
	input		read_rdid;
	input		read_sid;
	input		read_status;
	input		reset;
	input		sector_erase;
	output	[7:0]	status_out;
	input		wren;
	input		write;
endmodule
