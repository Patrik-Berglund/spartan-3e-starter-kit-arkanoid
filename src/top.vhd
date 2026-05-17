library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top is
  port (
    clk_50mhz : in  std_logic;
    -- Buttons
    btn_north  : in  std_logic;
    btn_south  : in  std_logic;
    btn_east   : in  std_logic;
    btn_west   : in  std_logic;
    -- VGA
    vga_red    : out std_logic;
    vga_green  : out std_logic;
    vga_blue   : out std_logic;
    vga_hsync  : out std_logic;
    vga_vsync  : out std_logic
  );
end entity top;

architecture rtl of top is
  signal rst : std_logic := '0';

  -- Debounced buttons
  signal btn_deb : std_logic_vector(3 downto 0);

  -- VGA signals
  signal pixel_x, pixel_y : unsigned(9 downto 0);
  signal active           : std_logic;
  signal frame_tick       : std_logic;

  -- Game outputs
  signal paddle_x   : unsigned(9 downto 0);
  signal ball_x     : unsigned(9 downto 0);
  signal ball_y     : unsigned(9 downto 0);
  signal t1x, t1y, t2x, t2y, t3x, t3y : unsigned(9 downto 0);
  signal brick_data : std_logic_vector(49 downto 0);
  signal s_dig4, s_dig3, s_dig2, s_dig1, s_dig0 : unsigned(3 downto 0);
  signal lives      : unsigned(2 downto 0);
  signal show_title : std_logic;
  signal show_over  : std_logic;
  signal show_pause : std_logic;

  -- Text overlay
  signal text_on  : std_logic;
  signal text_rgb : std_logic_vector(2 downto 0);

begin

  -- No external reset; use btn_north as reset
  rst <= btn_deb(3);

  -- Debounce all 4 buttons
  deb_inst : entity work.debounce
    generic map (G_WIDTH => 4, G_COUNT_MAX => 500000)
    port map (
      clk    => clk_50mhz,
      rst    => '0',
      input(0) => btn_south,
      input(1) => btn_east,
      input(2) => btn_west,
      input(3) => btn_north,
      output => btn_deb
    );

  -- VGA timing
  vga_inst : entity work.vga_timing
    port map (
      clk        => clk_50mhz,
      rst        => rst,
      hsync      => vga_hsync,
      vsync      => vga_vsync,
      active     => active,
      pixel_x    => pixel_x,
      pixel_y    => pixel_y,
      frame_tick => frame_tick
    );

  -- Game logic
  game_inst : entity work.game_logic
    port map (
      clk        => clk_50mhz,
      rst        => rst,
      frame_tick => frame_tick,
      btn_left   => btn_deb(2),  -- west
      btn_right  => btn_deb(1),  -- east
      btn_launch => btn_deb(0),  -- south
      paddle_x   => paddle_x,
      ball_x     => ball_x,
      ball_y     => ball_y,
      trail1_x   => t1x,
      trail1_y   => t1y,
      trail2_x   => t2x,
      trail2_y   => t2y,
      trail3_x   => t3x,
      trail3_y   => t3y,
      bricks     => brick_data,
      score_dig4 => s_dig4,
      score_dig3 => s_dig3,
      score_dig2 => s_dig2,
      score_dig1 => s_dig1,
      score_dig0 => s_dig0,
      lives      => lives,
      show_title => show_title,
      show_over  => show_over,
      show_pause => show_pause
    );

  -- Text renderer
  text_inst : entity work.text_renderer
    port map (
      pixel_x    => pixel_x,
      pixel_y    => pixel_y,
      score_dig4 => s_dig4,
      score_dig3 => s_dig3,
      score_dig2 => s_dig2,
      score_dig1 => s_dig1,
      score_dig0 => s_dig0,
      lives      => lives,
      show_title => show_title,
      show_over  => show_over,
      show_pause => show_pause,
      text_on    => text_on,
      text_rgb   => text_rgb
    );

  -- Pixel renderer
  render_inst : entity work.pixel_renderer
    port map (
      pixel_x   => pixel_x,
      pixel_y   => pixel_y,
      active    => active,
      paddle_x  => paddle_x,
      ball_x    => ball_x,
      ball_y    => ball_y,
      trail1_x  => t1x,
      trail1_y  => t1y,
      trail2_x  => t2x,
      trail2_y  => t2y,
      trail3_x  => t3x,
      trail3_y  => t3y,
      bricks    => brick_data,
      text_on   => text_on,
      text_rgb  => text_rgb,
      vga_red   => vga_red,
      vga_green => vga_green,
      vga_blue  => vga_blue
    );

end architecture rtl;
