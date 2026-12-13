---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B2
-- File         : pe_adpt_2_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity pe_adpt_2_rtl is
  generic (N : integer := 8);
  port (
    clk     : in  std_logic;
    reset   : in  std_logic;
    i_x     : in  std_logic_vector(N-1 downto 0);   -- input sample
    i_tronc : in  std_logic_vector(N-1 downto 0);   -- scaled error from PEadpt1
    out_reg : out std_logic_vector(N-1 downto 0);   -- registered sample to next PEadpt2
    w       : out std_logic_vector(N-1 downto 0)    -- coefficient to the FIR
  );
end pe_adpt_2_rtl;

architecture pe_lms_2 of pe_adpt_2_rtl is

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

  component tronc_rtl is
    generic (N : integer := 8);
    port (
      i_a   : in  std_logic_vector(2*N-1 downto 0);
      out_b : out std_logic_vector(N-1 downto 0)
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

  component reg16_rtl is
    generic (N : integer := 16);
    port (
      i_r        : in  std_logic_vector(N-1 downto 0);
      reset, clk : in  std_logic;
      out_r      : out std_logic_vector(N-1 downto 0)
    );
  end component;

  -- Internal signals
  signal s_mult : std_logic_vector(2*N-1 downto 0);  -- correction term
  signal s_sum  : std_logic_vector(2*N-1 downto 0);  -- next coefficient state
  signal s_acc  : std_logic_vector(2*N-1 downto 0);  -- current coefficient state

begin

  -- Update: s_acc + s_mult -> s_sum
  ADD1 : add_rtl
    generic map (N => 2*N)
    port map (
      i_a   => s_acc,
      i_b   => s_mult,
      reset => reset,
      out_c => s_sum
    );

  -- Correction: i_x * i_tronc -> s_mult
  MUL1 : mult_rtl
    generic map (N => N)
    port map (
      i_a   => i_x,
      i_b   => i_tronc,
      reset => reset,
      out_c => s_mult
    );

  -- Coefficient: 16 -> 8 bits
  TRONC1 : tronc_rtl
    generic map (N => N)
    port map (
      i_a   => s_acc,
      out_b => w
    );

  -- Delay path: i_x -> D -> out_reg
  REG1 : reg_rtl
    generic map (N => N)
    port map (
      i_r   => i_x,
      reset => reset,
      clk   => clk,
      out_r => out_reg
    );

  -- Coefficient state: s_sum -> D -> s_acc
  REG2 : reg16_rtl
    generic map (N => 2*N)
    port map (
      i_r   => s_sum,
      reset => reset,
      clk   => clk,
      out_r => s_acc
    );

end pe_lms_2;
