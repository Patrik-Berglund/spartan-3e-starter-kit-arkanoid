library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity text_renderer is
  port (
    pixel_x   : in  unsigned(9 downto 0);
    pixel_y   : in  unsigned(9 downto 0);
    -- Game state (score as 5 BCD digits)
    score_dig4 : in  unsigned(3 downto 0);
    score_dig3 : in  unsigned(3 downto 0);
    score_dig2 : in  unsigned(3 downto 0);
    score_dig1 : in  unsigned(3 downto 0);
    score_dig0 : in  unsigned(3 downto 0);
    lives     : in  unsigned(2 downto 0);
    show_title: in  std_logic;  -- "PRESS START"
    show_over : in  std_logic;  -- "GAME OVER"
    show_pause: in  std_logic;  -- "PAUSED"
    -- Output
    text_on   : out std_logic;
    text_rgb  : out std_logic_vector(2 downto 0)
  );
end entity text_renderer;

architecture rtl of text_renderer is
  -- Text is rendered at 8x8 pixel character cells
  -- Score displayed at row 0, col 0: "SCORE:XXXXX"
  -- Lives displayed at row 0, col 72: "LIVES:X"
  -- Center messages at row 28 (y=224): "PRESS START" or "GAME OVER"

  constant SCORE_ROW : integer := 1;  -- pixel row 8
  constant SCORE_COL : integer := 1;  -- pixel col 8
  constant LIVES_COL : integer := 72; -- pixel col 576
  constant MSG_ROW   : integer := 28; -- pixel row 224
  constant MSG_COL   : integer := 34; -- pixel col 272 (centered-ish for 11 chars)

  signal char_col   : unsigned(6 downto 0);
  signal char_row   : unsigned(5 downto 0);
  signal sub_x      : unsigned(2 downto 0);
  signal sub_y      : unsigned(2 downto 0);

  signal char_code  : unsigned(6 downto 0);
  signal font_data  : std_logic_vector(7 downto 0);
  signal pixel_bit  : std_logic;
  signal active_text: std_logic;
  signal rgb_out    : std_logic_vector(2 downto 0);

begin

  -- Character cell position
  char_col <= pixel_x(9 downto 3);
  char_row <= pixel_y(8 downto 3);
  sub_x    <= pixel_x(2 downto 0);
  sub_y    <= pixel_y(2 downto 0);

  -- Character lookup based on position
  process(char_col, char_row, score_dig4, score_dig3, score_dig2, score_dig1, score_dig0,
          lives, show_title, show_over, show_pause)
    variable col_i : integer;
    variable row_i : integer;
    variable rel_col : integer;
  begin
    active_text <= '0';
    char_code <= to_unsigned(32, 7);  -- space
    rgb_out <= "111";  -- white text

    col_i := to_integer(char_col);
    row_i := to_integer(char_row);

    -- Score line: row 1, cols 1-11 "SCORE:XXXXX"
    if row_i = SCORE_ROW and col_i >= SCORE_COL and col_i < SCORE_COL + 11 then
      active_text <= '1';
      rel_col := col_i - SCORE_COL;
      case rel_col is
        when 0 => char_code <= to_unsigned(83, 7);  -- S
        when 1 => char_code <= to_unsigned(67, 7);  -- C
        when 2 => char_code <= to_unsigned(79, 7);  -- O
        when 3 => char_code <= to_unsigned(82, 7);  -- R
        when 4 => char_code <= to_unsigned(69, 7);  -- E
        when 5 => char_code <= to_unsigned(58, 7);  -- :
        when 6 => char_code <= to_unsigned(48, 7) + resize(score_dig4, 7);
        when 7 => char_code <= to_unsigned(48, 7) + resize(score_dig3, 7);
        when 8 => char_code <= to_unsigned(48, 7) + resize(score_dig2, 7);
        when 9 => char_code <= to_unsigned(48, 7) + resize(score_dig1, 7);
        when 10 => char_code <= to_unsigned(48, 7) + resize(score_dig0, 7);
        when others => null;
      end case;

    -- Lives: row 1, cols 72-78 "LIVES:X"
    elsif row_i = SCORE_ROW and col_i >= LIVES_COL and col_i < LIVES_COL + 7 then
      active_text <= '1';
      rel_col := col_i - LIVES_COL;
      case rel_col is
        when 0 => char_code <= to_unsigned(76, 7);  -- L
        when 1 => char_code <= to_unsigned(73, 7);  -- I
        when 2 => char_code <= to_unsigned(86, 7);  -- V
        when 3 => char_code <= to_unsigned(69, 7);  -- E
        when 4 => char_code <= to_unsigned(83, 7);  -- S
        when 5 => char_code <= to_unsigned(58, 7);  -- :
        when 6 => char_code <= to_unsigned(48, 7) + resize(lives, 7);
        when others => null;
      end case;

    -- Center message: "PRESS START" (11 chars) at row 28, col 34
    elsif show_title = '1' and row_i = MSG_ROW and col_i >= MSG_COL and col_i < MSG_COL + 11 then
      active_text <= '1';
      rgb_out <= "110";  -- yellow
      rel_col := col_i - MSG_COL;
      case rel_col is
        when 0  => char_code <= to_unsigned(80, 7);  -- P
        when 1  => char_code <= to_unsigned(82, 7);  -- R
        when 2  => char_code <= to_unsigned(69, 7);  -- E
        when 3  => char_code <= to_unsigned(83, 7);  -- S
        when 4  => char_code <= to_unsigned(83, 7);  -- S
        when 5  => char_code <= to_unsigned(32, 7);  -- (space)
        when 6  => char_code <= to_unsigned(83, 7);  -- S
        when 7  => char_code <= to_unsigned(84, 7);  -- T
        when 8  => char_code <= to_unsigned(65, 7);  -- A
        when 9  => char_code <= to_unsigned(82, 7);  -- R
        when 10 => char_code <= to_unsigned(84, 7);  -- T
        when others => null;
      end case;

    -- Center message: "GAME OVER" (9 chars) at row 28, col 35
    elsif show_over = '1' and row_i = MSG_ROW and col_i >= MSG_COL and col_i < MSG_COL + 9 then
      active_text <= '1';
      rgb_out <= "100";  -- red
      rel_col := col_i - MSG_COL;
      case rel_col is
        when 0 => char_code <= to_unsigned(71, 7);  -- G
        when 1 => char_code <= to_unsigned(65, 7);  -- A
        when 2 => char_code <= to_unsigned(77, 7);  -- M
        when 3 => char_code <= to_unsigned(69, 7);  -- E
        when 4 => char_code <= to_unsigned(32, 7);  -- (space)
        when 5 => char_code <= to_unsigned(79, 7);  -- O
        when 6 => char_code <= to_unsigned(86, 7);  -- V
        when 7 => char_code <= to_unsigned(69, 7);  -- E
        when 8 => char_code <= to_unsigned(82, 7);  -- R
        when others => null;
      end case;

    -- "PAUSED" (6 chars) at row 28, col 37
    elsif show_pause = '1' and row_i = MSG_ROW and col_i >= 37 and col_i < 37 + 6 then
      active_text <= '1';
      rgb_out <= "110";  -- yellow
      rel_col := col_i - 37;
      case rel_col is
        when 0 => char_code <= to_unsigned(80, 7);  -- P
        when 1 => char_code <= to_unsigned(65, 7);  -- A
        when 2 => char_code <= to_unsigned(85, 7);  -- U
        when 3 => char_code <= to_unsigned(83, 7);  -- S
        when 4 => char_code <= to_unsigned(69, 7);  -- E
        when 5 => char_code <= to_unsigned(68, 7);  -- D
        when others => null;
      end case;
    end if;
  end process;

  -- Font ROM instance
  font_inst : entity work.font_rom
    port map (
      char_code => char_code,
      row       => sub_y,
      data      => font_data
    );

  -- Select pixel bit (MSB = leftmost pixel)
  pixel_bit <= font_data(7 - to_integer(sub_x));

  -- Output
  text_on  <= active_text and pixel_bit;
  text_rgb <= rgb_out;

end architecture rtl;
