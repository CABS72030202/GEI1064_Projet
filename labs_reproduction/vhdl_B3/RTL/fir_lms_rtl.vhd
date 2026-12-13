---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B2
-- File         : fir_lms_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity fir_lms_rtl is
  generic (N : integer := 8);
  port (
    clk       : in  std_logic;
    reset     : in  std_logic;
    i_x       : in  std_logic_vector(N-1 downto 0);     -- input sample x[n]
    i_x_ref   : in  std_logic_vector(N-1 downto 0);     -- reference sample
    mu        : in  std_logic_vector(N-1 downto 0);     -- step size
    out_x_est : out std_logic_vector(2*N-1 downto 0)    -- filter output
  );
end fir_lms_rtl;

architecture fir_lms of fir_lms_rtl is

  -- Component declarations
  component fir_rtl is
    generic (N : integer := 8);
    port (
      clk    : in  std_logic;
      reset  : in  std_logic;
      i_x1   : in  std_logic_vector(N-1 downto 0);
      w1     : in  std_logic_vector(N-1 downto 0);
      w2     : in  std_logic_vector(N-1 downto 0);
      w3     : in  std_logic_vector(N-1 downto 0);
      w4     : in  std_logic_vector(N-1 downto 0);
      w5     : in  std_logic_vector(N-1 downto 0);
      out_s5 : out std_logic_vector(2*N-1 downto 0)
    );
  end component;

  component lms_rtl is
    generic (N : integer := 8);
    port (
      clk       : in  std_logic;
      reset     : in  std_logic;
      i_x       : in  std_logic_vector(N-1 downto 0);
      i_x_ref   : in  std_logic_vector(N-1 downto 0);
      out_x_est : in  std_logic_vector(2*N-1 downto 0);
      mu        : in  std_logic_vector(N-1 downto 0);
      w1        : out std_logic_vector(N-1 downto 0);
      w2        : out std_logic_vector(N-1 downto 0);
      w3        : out std_logic_vector(N-1 downto 0);
      w4        : out std_logic_vector(N-1 downto 0);
      w5        : out std_logic_vector(N-1 downto 0)
    );
  end component;

  -- Coefficients from the LMS to the FIR
  signal s_w1, s_w2, s_w3, s_w4, s_w5 : std_logic_vector(N-1 downto 0);

  -- FIR output, fed back to the LMS (an output port cannot be read)
  signal s_x_est : std_logic_vector(2*N-1 downto 0);

begin

  -- FIR filter from Lab B1
  FIR1 : fir_rtl
    generic map (N => N)
    port map (
      clk    => clk,
      reset  => reset,
      i_x1   => i_x,
      w1     => s_w1,
      w2     => s_w2,
      w3     => s_w3,
      w4     => s_w4,
      w5     => s_w5,
      out_s5 => s_x_est
    );

  -- LMS adaptation
  LMS1 : lms_rtl
    generic map (N => N)
    port map (
      clk       => clk,
      reset     => reset,
      i_x       => i_x,
      i_x_ref   => i_x_ref,
      out_x_est => s_x_est,
      mu        => mu,
      w1        => s_w1,
      w2        => s_w2,
      w3        => s_w3,
      w4        => s_w4,
      w5        => s_w5
    );

  out_x_est <= s_x_est;

end fir_lms;
