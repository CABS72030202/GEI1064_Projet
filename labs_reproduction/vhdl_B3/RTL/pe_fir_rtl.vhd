---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B1
-- File         : pe_fir_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity pe_fir_rtl is
  generic (N : integer := 8);
  port (
    clk   : in  std_logic;
    reset : in  std_logic;
    i_x   : in  std_logic_vector(N-1 downto 0);     -- input sample
    w     : in  std_logic_vector(N-1 downto 0);     -- coefficient
    i_s   : in  std_logic_vector(2*N-1 downto 0);   -- partial sum from previous PE
    out_x : out std_logic_vector(N-1 downto 0);     -- registered sample to next PE
    out_s : out std_logic_vector(2*N-1 downto 0)    -- partial sum to next PE
  );
end pe_fir_rtl;

architecture structural of pe_fir_rtl is

  -- Component declarations
  component add_rtl is
    generic (N : integer := 16);
    port (
      i_a, i_b : in  std_logic_vector(N-1 downto 0);
      reset    : in  std_logic;
      out_c    : out std_logic_vector(N-1 downto 0)
    );
  end component;

  component mult_rtl is
    generic (N : integer := 8);
    port (
      i_a, i_b : in  std_logic_vector(N-1 downto 0);
      reset    : in  std_logic;
      out_c    : out std_logic_vector(2*N-1 downto 0)
    );
  end component;

  component reg_rtl is
    generic (N : integer := 8);
    port (
      i_r        : in  std_logic_vector(N-1 downto 0);
      reset, clk : in  std_logic;
      out_r      : out std_logic_vector(N-1 downto 0)
    );
  end component;

  -- Internal signals
  signal s_mult : std_logic_vector(2*N-1 downto 0); -- product from the multiplier to the adder

begin

  -- Delay path: i_x -> D -> out_x
  reg1 : reg_rtl
    generic map (N => N)
    port map (
      i_r   => i_x,
      reset => reset,
      clk   => clk,
      out_r => out_x
    );

  -- Product: i_x * w -> s_mult
  mult1 : mult_rtl
    generic map (N => N)
    port map (
      i_a   => i_x,
      i_b   => w,
      reset => reset,
      out_c => s_mult
    );

  -- Accumulation: i_s + s_mult -> out_s
  add1 : add_rtl
    generic map (N => 2*N)
    port map (
      i_a   => i_s,
      i_b   => s_mult,
      reset => reset,
      out_c => out_s
    );

end structural;
