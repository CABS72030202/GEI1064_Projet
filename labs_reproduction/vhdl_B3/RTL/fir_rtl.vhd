---------------------------------------------------------------------
-- Project      : GEI1064 - Lab B1
-- File         : fir_rtl.vhd
---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity fir_rtl is
  generic (N : integer := 8);
  port (
    clk    : in  std_logic;
    reset  : in  std_logic;
    i_x1   : in  std_logic_vector(N-1 downto 0);     -- input sample x[n]
    w1     : in  std_logic_vector(N-1 downto 0);     -- coefficients
    w2     : in  std_logic_vector(N-1 downto 0);
    w3     : in  std_logic_vector(N-1 downto 0);
    w4     : in  std_logic_vector(N-1 downto 0);
    w5     : in  std_logic_vector(N-1 downto 0);
    out_s5 : out std_logic_vector(2*N-1 downto 0)    -- filter output Sout
  );
end fir_rtl;

architecture structural of fir_rtl is

  -- Component declaration
  component pe_fir_rtl is
    generic (N : integer := 8);
    port (
      clk   : in  std_logic;
      reset : in  std_logic;
      i_x   : in  std_logic_vector(N-1 downto 0);
      w     : in  std_logic_vector(N-1 downto 0);
      i_s   : in  std_logic_vector(2*N-1 downto 0);
      out_x : out std_logic_vector(N-1 downto 0);
      out_s : out std_logic_vector(2*N-1 downto 0)
    );
  end component;

  -- Delay chain: registered samples between PEs (x[n-1] to x[n-4])
  signal s_x2, s_x3, s_x4, s_x5 : std_logic_vector(N-1 downto 0);

  -- Accumulation chain: partial sums between PEs (0, S1 to S4)
  signal s_s0                   : std_logic_vector(2*N-1 downto 0);
  signal s_s1, s_s2, s_s3, s_s4 : std_logic_vector(2*N-1 downto 0);

begin

  -- First PE has no previous partial sum: force it to zero
  s_s0 <= (others => '0');

  -- PE 1: S1 = 0 + x[n]*w1
  pe1 : pe_fir_rtl
    generic map (N => N)
    port map (
      clk   => clk,
      reset => reset,
      i_x   => i_x1,
      w     => w1,
      i_s   => s_s0,
      out_x => s_x2,
      out_s => s_s1
    );

  -- PE 2: S2 = S1 + x[n-1]*w2
  pe2 : pe_fir_rtl
    generic map (N => N)
    port map (
      clk   => clk,
      reset => reset,
      i_x   => s_x2,
      w     => w2,
      i_s   => s_s1,
      out_x => s_x3,
      out_s => s_s2
    );

  -- PE 3: S3 = S2 + x[n-2]*w3
  pe3 : pe_fir_rtl
    generic map (N => N)
    port map (
      clk   => clk,
      reset => reset,
      i_x   => s_x3,
      w     => w3,
      i_s   => s_s2,
      out_x => s_x4,
      out_s => s_s3
    );

  -- PE 4: S4 = S3 + x[n-3]*w4
  pe4 : pe_fir_rtl
    generic map (N => N)
    port map (
      clk   => clk,
      reset => reset,
      i_x   => s_x4,
      w     => w4,
      i_s   => s_s3,
      out_x => s_x5,
      out_s => s_s4
    );

  -- PE 5: Sout = S4 + x[n-4]*w5
  pe5 : pe_fir_rtl
    generic map (N => N)
    port map (
      clk   => clk,
      reset => reset,
      i_x   => s_x5,
      w     => w5,
      i_s   => s_s4,
      out_x => open,
      out_s => out_s5
    );

end structural;
