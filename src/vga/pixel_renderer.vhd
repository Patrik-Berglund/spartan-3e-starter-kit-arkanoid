library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pixel_renderer is
  port (
    pixel_x    : in  unsigned(9 downto 0);
    pixel_y    : in  unsigned(9 downto 0);
    active     : in  std_logic;
    -- Paddle
    paddle_x   : in  unsigned(9 downto 0);
    -- Ball
    ball_x     : in  unsigned(9 downto 0);
    ball_y     : in  unsigned(9 downto 0);
    -- Trail (3 previous positions)
    trail1_x   : in  unsigned(9 downto 0);
    trail1_y   : in  unsigned(9 downto 0);
    trail2_x   : in  unsigned(9 downto 0);
    trail2_y   : in  unsigned(9 downto 0);
    trail3_x   : in  unsigned(9 downto 0);
    trail3_y   : in  unsigned(9 downto 0);
    -- Bricks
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
  constant PADDLE_Y     : integer := 450;
  constant PADDLE_W     : integer := 64;
  constant PADDLE_H     : integer := 8;
  constant BALL_SIZE    : integer := 6;
  constant BALL_R2      : integer := 5;  -- radius^2 threshold for circle (r~2.2)
  constant BRICK_W      : integer := 62;
  constant BRICK_H      : integer := 14;
  constant BRICK_COLS   : integer := 10;
  constant BRICK_ROWS   : integer := 5;
  constant BRICK_TOP    : integer := 40;
  constant BRICK_PITCH_X: integer := 64;
  constant BRICK_PITCH_Y: integer := 16;

  signal in_paddle : std_logic;
  signal in_ball   : std_logic;
  signal in_trail1 : std_logic;
  signal in_trail2 : std_logic;
  signal in_trail3 : std_logic;
  signal in_brick  : std_logic;
  signal brick_rgb : std_logic_vector(2 downto 0);
  signal rgb       : std_logic_vector(2 downto 0);

  -- Circle test function: is pixel within circle of given top-left corner?
  -- Center at (corner + 2, corner + 2), test (dx-2)^2 + (dy-2)^2 <= R2
  function in_circle(px, py, cx, cy : unsigned(9 downto 0); r2 : integer) return std_logic is
    variable dx, dy : signed(10 downto 0);
    variable dist : signed(10 downto 0);
  begin
    dx := signed('0' & px) - signed('0' & cx) - 2;
    dy := signed('0' & py) - signed('0' & cy) - 2;
    if (dx*dx + dy*dy) <= r2 then
      return '1';
    else
      return '0';
    end if;
  end function;

begin

  -- Paddle
  in_paddle <= '1' when pixel_x >= paddle_x
                    and pixel_x < paddle_x + PADDLE_W
                    and pixel_y >= PADDLE_Y
                    and pixel_y < PADDLE_Y + PADDLE_H
               else '0';

  -- Ball (circle)
  in_ball <= in_circle(pixel_x, pixel_y, ball_x, ball_y, BALL_R2);

  -- Trail circles (same radius)
  in_trail1 <= in_circle(pixel_x, pixel_y, trail1_x, trail1_y, BALL_R2);
  in_trail2 <= in_circle(pixel_x, pixel_y, trail2_x, trail2_y, BALL_R2);
  in_trail3 <= in_circle(pixel_x, pixel_y, trail3_x, trail3_y, BALL_R2);

  -- Brick hit test
  process(pixel_x, pixel_y, bricks)
    variable col_v, row_v : integer;
    variable local_x, local_y : integer;
    variable idx_v : integer;
  begin
    in_brick <= '0';
    brick_rgb <= "000";

    if pixel_y >= BRICK_TOP and pixel_y < BRICK_TOP + (BRICK_ROWS * BRICK_PITCH_Y) then
      row_v := to_integer(pixel_y - BRICK_TOP) / BRICK_PITCH_Y;
      local_y := to_integer(pixel_y - BRICK_TOP) - (row_v * BRICK_PITCH_Y);
      col_v := to_integer(pixel_x) / BRICK_PITCH_X;
      local_x := to_integer(pixel_x) - (col_v * BRICK_PITCH_X);

      if col_v < BRICK_COLS and local_x < BRICK_W and local_y < BRICK_H then
        idx_v := row_v * BRICK_COLS + col_v;
        if bricks(idx_v) = '1' then
          in_brick <= '1';
          case row_v is
            when 0 => brick_rgb <= "100";
            when 1 => brick_rgb <= "110";
            when 2 => brick_rgb <= "010";
            when 3 => brick_rgb <= "011";
            when 4 => brick_rgb <= "001";
            when others => brick_rgb <= "111";
          end case;
        end if;
      end if;
    end if;
  end process;

  -- Priority: text > ball > trail1 > trail2 > trail3 > paddle > brick > bg
  process(active, text_on, text_rgb, in_ball, in_trail1, in_trail2, in_trail3,
          in_paddle, in_brick, brick_rgb)
  begin
    if active = '0' then
      rgb <= "000";
    elsif text_on = '1' then
      rgb <= text_rgb;
    elsif in_ball = '1' then
      rgb <= "111";  -- white
    elsif in_trail1 = '1' then
      rgb <= "110";  -- yellow (bright trail)
    elsif in_trail2 = '1' then
      rgb <= "100";  -- red (medium trail)
    elsif in_trail3 = '1' then
      rgb <= "001";  -- blue (dim trail)
    elsif in_paddle = '1' then
      rgb <= "111";
    elsif in_brick = '1' then
      rgb <= brick_rgb;
    else
      rgb <= "000";
    end if;
  end process;

  vga_red   <= rgb(2);
  vga_green <= rgb(1);
  vga_blue  <= rgb(0);

end architecture rtl;
