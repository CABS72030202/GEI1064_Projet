---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B2
-- File         : lms_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity lms_rtl is
  generic (N : integer := 8);
  port (
    clk       : in  std_logic;
    reset     : in  std_logic;
    i_x       : in  std_logic_vector(N-1 downto 0);     -- input sample x[n]
    i_x_ref   : in  std_logic_vector(N-1 downto 0);     -- reference sample
    out_x_est : in  std_logic_vector(2*N-1 downto 0);   -- FIR output
    mu        : in  std_logic_vector(N-1 downto 0);     -- step size
    w1        : out std_logic_vector(N-1 downto 0);     -- coefficients
    w2        : out std_logic_vector(N-1 downto 0);
    w3        : out std_logic_vector(N-1 downto 0);
    w4        : out std_logic_vector(N-1 downto 0);
    w5        : out std_logic_vector(N-1 downto 0)
  );
end lms_rtl;

architecture lms of lms_rtl is

  -- Component declarations
  component pe_adpt_1_rtl is
    generic (N : integer := 8);
    port (
      reset     : in  std_logic;
      i_x_ref   : in  std_logic_vector(N-1 downto 0);
      out_x_est : in  std_logic_vector(2*N-1 downto 0);
      mu        : in  std_logic_vector(N-1 downto 0);
      out_tronc : out std_logic_vector(N-1 downto 0)
    );
  end component;

  component pe_adpt_2_rtl is
    generic (N : integer := 8);
    port (
      clk     : in  std_logic;
      reset   : in  std_logic;
      i_x     : in  std_logic_vector(N-1 downto 0);
      i_tronc : in  std_logic_vector(N-1 downto 0);
      out_reg : out std_logic_vector(N-1 downto 0);
      w       : out std_logic_vector(N-1 downto 0)
    );
  end component;

  -- Scaled error shared by the five PEadpt2
  signal s_tronc : std_logic_vector(N-1 downto 0);

  -- Delay chain: registered samples between PEadpt2 (x[n-1] to x[n-4])
  signal s_reg1, s_reg2, s_reg3, s_reg4 : std_logic_vector(N-1 downto 0);

begin

  -- PEadpt2 1: x[n] -> w1
  PE2_1 : pe_adpt_2_rtl
    generic map (N => N)
    port map (
      clk     => clk,
      reset   => reset,
      i_x     => i_x,
      i_tronc => s_tronc,
      out_reg => s_reg1,
      w       => w1
    );

  -- PEadpt2 2: x[n-1] -> w2
  PE2_2 : pe_adpt_2_rtl
    generic map (N => N)
    port map (
      clk     => clk,
      reset   => reset,
      i_x     => s_reg1,
      i_tronc => s_tronc,
      out_reg => s_reg2,
      w       => w2
    );

  -- PEadpt2 3: x[n-2] -> w3
  PE2_3 : pe_adpt_2_rtl
    generic map (N => N)
    port map (
      clk     => clk,
      reset   => reset,
      i_x     => s_reg2,
      i_tronc => s_tronc,
      out_reg => s_reg3,
      w       => w3
    );

  -- PEadpt2 4: x[n-3] -> w4
  PE2_4 : pe_adpt_2_rtl
    generic map (N => N)
    port map (
      clk     => clk,
      reset   => reset,
      i_x     => s_reg3,
      i_tronc => s_tronc,
      out_reg => s_reg4,
      w       => w4
    );

  -- PEadpt2 5: x[n-4] -> w5
  PE2_5 : pe_adpt_2_rtl
    generic map (N => N)
    port map (
      clk     => clk,
      reset   => reset,
      i_x     => s_reg4,
      i_tronc => s_tronc,
      out_reg => open,
      w       => w5
    );

  -- PEadpt1: scaled error
  PE1_1 : pe_adpt_1_rtl
    generic map (N => N)
    port map (
      reset     => reset,
      i_x_ref   => i_x_ref,
      out_x_est => out_x_est,
      mu        => mu,
      out_tronc => s_tronc
    );

end lms;
