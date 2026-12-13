---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B2
-- File         : pe_adpt_1_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity pe_adpt_1_rtl is
  generic (N : integer := 8);
  port (
    reset     : in  std_logic;
    i_x_ref   : in  std_logic_vector(N-1 downto 0);     -- reference sample
    out_x_est : in  std_logic_vector(2*N-1 downto 0);   -- FIR output
    mu        : in  std_logic_vector(N-1 downto 0);     -- step size
    out_tronc : out std_logic_vector(N-1 downto 0)      -- scaled error to PEadpt2
  );
end pe_adpt_1_rtl;

architecture pe_lms_1 of pe_adpt_1_rtl is

  -- Component declarations
  component tronc_rtl is
    generic (N : integer := 8);
    port (
      i_a   : in  std_logic_vector(2*N-1 downto 0);
      out_b : out std_logic_vector(N-1 downto 0)
    );
  end component;

  component sous_rtl is
    generic (N : integer := 8);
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

  -- Internal signals
  signal s_x_est : std_logic_vector(N-1 downto 0);     -- truncated estimate
  signal s_err   : std_logic_vector(N-1 downto 0);     -- error
  signal s_mult  : std_logic_vector(2*N-1 downto 0);   -- mu * error

begin

  -- Estimate: 16 -> 8 bits
  TRONC1 : tronc_rtl
    generic map (N => N)
    port map (
      i_a   => out_x_est,
      out_b => s_x_est
    );

  -- Error: i_x_ref - estimate
  SOUS1 : sous_rtl
    generic map (N => N)
    port map (
      i_a   => i_x_ref,
      i_b   => s_x_est,
      reset => reset,
      out_c => s_err
    );

  -- Product: mu * error
  MULT1 : mult_rtl
    generic map (N => N)
    port map (
      i_a   => s_err,
      i_b   => mu,
      reset => reset,
      out_c => s_mult
    );

  -- Scaled error: 16 -> 8 bits
  TRONC2 : tronc_rtl
    generic map (N => N)
    port map (
      i_a   => s_mult,
      out_b => out_tronc
    );

end pe_lms_1;
