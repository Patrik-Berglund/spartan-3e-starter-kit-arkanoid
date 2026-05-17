library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pixel_renderer is
  port (
    pixel_x    : in  unsigned(9 downto 0);
    pixel_y    : in  unsigned(9 downto 0);
    active     : in  std_logic;
    -- Paddle
    paddle_x   : in  unsigned(9 downto 0);  -- left edge
    -- Ball
    ball_x     : in  unsigned(9 downto 0);
    ball_y     : in  unsigned(9 downto 0);
    -- Bricks: 10 cols x 5 rows = 50 bits
    bricks     : in  std_logic_vector(49 downto 0);
    -- Text overlay
    text_on    : in  std_logic;
    text_rgb   : in  std_logic_vector(2 downto 0);
    -- Output
    vga_red    : out std_logic;
    vga_green  : out std_logic;
    vga_blue   : out std_logic
  );
end entity pixel_renderer;

architecture rtl of pixel_renderer is
  -- Game area constants
  constant PADDLE_Y     : integer := 450;
  constant PADDLE_W     : integer := 64;
  constant PADDLE_H     : integer := 8;
  constant BALL_SIZE    : integer := 6;
  constant BRICK_W      : integer := 62;  -- 640/10 = 64, minus 2 for gap
  constant BRICK_H      : integer := 14;  -- 16 minus 2 for gap
  constant BRICK_COLS   : integer := 10;
  constant BRICK_ROWS   : integer := 5;
  constant BRICK_TOP    : integer := 40;
  constant BRICK_PITCH_X: integer := 64;
  constant BRICK_PITCH_Y: integer := 16;

  signal in_paddle : std_logic;
  signal in_ball   : std_logic;
  signal in_brick  : std_logic;
  signal brick_col : integer range 0 to 9;
  signal brick_row : integer range 0 to 4;
  signal brick_idx : integer range 0 to 49;
  signal brick_rgb : std_logic_vector(2 downto 0);
  signal rgb       : std_logic_vector(2 downto 0);
begin

  -- Paddle hit test
  in_paddle <= '1' when pixel_x >= paddle_x
                    and pixel_x < paddle_x + PADDLE_W
                    and pixel_y >= PADDLE_Y
                    and pixel_y < PADDLE_Y + PADDLE_H
               else '0';

  -- Ball hit test
  in_ball <= '1' when pixel_x >= ball_x
                  and pixel_x < ball_x + BALL_SIZE
                  and pixel_y >= ball_y
                  and pixel_y < ball_y + BALL_SIZE
             else '0';

  -- Brick hit test
  process(pixel_x, pixel_y, bricks)
    variable col_v : integer;
    variable row_v : integer;
    variable local_x : integer;
    variable local_y : integer;
    variable idx_v : integer;
  begin
    in_brick <= '0';
    brick_rgb <= "000";

    -- Check if pixel is in brick region
    if pixel_y >= BRICK_TOP and pixel_y < BRICK_TOP + (BRICK_ROWS * BRICK_PITCH_Y) then
      row_v := to_integer(pixel_y - BRICK_TOP) / BRICK_PITCH_Y;
      local_y := to_integer(pixel_y - BRICK_TOP) - (row_v * BRICK_PITCH_Y);

      col_v := to_integer(pixel_x) / BRICK_PITCH_X;
      local_x := to_integer(pixel_x) - (col_v * BRICK_PITCH_X);

      if col_v < BRICK_COLS and local_x < BRICK_W and local_y < BRICK_H then
        idx_v := row_v * BRICK_COLS + col_v;
        if bricks(idx_v) = '1' then
          in_brick <= '1';
          -- Color by row
          case row_v is
            when 0 => brick_rgb <= "100";  -- red
            when 1 => brick_rgb <= "110";  -- yellow
            when 2 => brick_rgb <= "010";  -- green
            when 3 => brick_rgb <= "011";  -- cyan
            when 4 => brick_rgb <= "001";  -- blue
            when others => brick_rgb <= "111";
          end case;
        end if;
      end if;
    end if;
  end process;

  -- Priority mux: text > ball > paddle > brick > background
  process(active, text_on, text_rgb, in_ball, in_paddle, in_brick, brick_rgb)
  begin
    if active = '0' then
      rgb <= "000";
    elsif text_on = '1' then
      rgb <= text_rgb;
    elsif in_ball = '1' then
      rgb <= "111";  -- white ball
    elsif in_paddle = '1' then
      rgb <= "111";  -- white paddle
    elsif in_brick = '1' then
      rgb <= brick_rgb;
    else
      rgb <= "000";  -- black background
    end if;
  end process;

  vga_red   <= rgb(2);
  vga_green <= rgb(1);
  vga_blue  <= rgb(0);

end architecture rtl;
