	component asmi is
		port (
			addr          : in  std_logic_vector(23 downto 0) := (others => 'X'); -- addr
			bulk_erase    : in  std_logic                     := 'X';             -- bulk_erase
			busy          : out std_logic;                                        -- busy
			clkin         : in  std_logic                     := 'X';             -- clk
			data_valid    : out std_logic;                                        -- data_valid
			datain        : in  std_logic_vector(7 downto 0)  := (others => 'X'); -- datain
			dataout       : out std_logic_vector(7 downto 0);                     -- dataout
			epcs_id       : out std_logic_vector(7 downto 0);                     -- epcs_id
			illegal_erase : out std_logic;                                        -- illegal_erase
			illegal_write : out std_logic;                                        -- illegal_write
			rden          : in  std_logic                     := 'X';             -- rden
			rdid_out      : out std_logic_vector(7 downto 0);                     -- rdid_out
			read          : in  std_logic                     := 'X';             -- read
			read_address  : out std_logic_vector(23 downto 0);                    -- read_address
			read_rdid     : in  std_logic                     := 'X';             -- read_rdid
			read_sid      : in  std_logic                     := 'X';             -- read_sid
			read_status   : in  std_logic                     := 'X';             -- read_status
			reset         : in  std_logic                     := 'X';             -- reset
			sector_erase  : in  std_logic                     := 'X';             -- sector_erase
			status_out    : out std_logic_vector(7 downto 0);                     -- status_out
			wren          : in  std_logic                     := 'X';             -- wren
			write         : in  std_logic                     := 'X'              -- write
		);
	end component asmi;

	u0 : component asmi
		port map (
			addr          => CONNECTED_TO_addr,          --          addr.addr
			bulk_erase    => CONNECTED_TO_bulk_erase,    --    bulk_erase.bulk_erase
			busy          => CONNECTED_TO_busy,          --          busy.busy
			clkin         => CONNECTED_TO_clkin,         --         clkin.clk
			data_valid    => CONNECTED_TO_data_valid,    --    data_valid.data_valid
			datain        => CONNECTED_TO_datain,        --        datain.datain
			dataout       => CONNECTED_TO_dataout,       --       dataout.dataout
			epcs_id       => CONNECTED_TO_epcs_id,       --       epcs_id.epcs_id
			illegal_erase => CONNECTED_TO_illegal_erase, -- illegal_erase.illegal_erase
			illegal_write => CONNECTED_TO_illegal_write, -- illegal_write.illegal_write
			rden          => CONNECTED_TO_rden,          --          rden.rden
			rdid_out      => CONNECTED_TO_rdid_out,      --      rdid_out.rdid_out
			read          => CONNECTED_TO_read,          --          read.read
			read_address  => CONNECTED_TO_read_address,  --  read_address.read_address
			read_rdid     => CONNECTED_TO_read_rdid,     --     read_rdid.read_rdid
			read_sid      => CONNECTED_TO_read_sid,      --      read_sid.read_sid
			read_status   => CONNECTED_TO_read_status,   --   read_status.read_status
			reset         => CONNECTED_TO_reset,         --         reset.reset
			sector_erase  => CONNECTED_TO_sector_erase,  --  sector_erase.sector_erase
			status_out    => CONNECTED_TO_status_out,    --    status_out.status_out
			wren          => CONNECTED_TO_wren,          --          wren.wren
			write         => CONNECTED_TO_write          --         write.write
		);

