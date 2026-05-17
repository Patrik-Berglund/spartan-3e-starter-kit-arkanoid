library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity game_logic is
  port (
    clk        : in  std_logic;
    rst        : in  std_logic;
    frame_tick : in  std_logic;
    btn_left   : in  std_logic;
    btn_right  : in  std_logic;
    btn_launch : in  std_logic;
    paddle_x   : out unsigned(9 downto 0);
    ball_x     : out unsigned(9 downto 0);
    ball_y     : out unsigned(9 downto 0);
    trail1_x   : out unsigned(9 downto 0);
    trail1_y   : out unsigned(9 downto 0);
    trail2_x   : out unsigned(9 downto 0);
    trail2_y   : out unsigned(9 downto 0);
    trail3_x   : out unsigned(9 downto 0);
    trail3_y   : out unsigned(9 downto 0);
    bricks     : out std_logic_vector(49 downto 0);
    score_dig4 : out unsigned(3 downto 0);
    score_dig3 : out unsigned(3 downto 0);
    score_dig2 : out unsigned(3 downto 0);
    score_dig1 : out unsigned(3 downto 0);
    score_dig0 : out unsigned(3 downto 0);
    lives      : out unsigned(2 downto 0);
    show_title : out std_logic;
    show_over  : out std_logic;
    show_pause : out std_logic
  );
end entity game_logic;

architecture rtl of game_logic is
  constant FRAC : integer := 6;
  constant W    : integer := 17;  -- signed width: 1 sign + 10 integer + 6 frac
  constant SCREEN_W  : integer := 640;
  constant SCREEN_H  : integer := 480;
  constant PADDLE_W  : integer := 64;
  constant PADDLE_Y  : integer := 450;
  constant BALL_SIZE : integer := 6;
  constant PAD_SPEED : integer := 4;
  constant BRICK_COLS: integer := 10;
  constant BRICK_ROWS: integer := 5;
  constant BRICK_TOP : integer := 40;
  constant BPX       : integer := 64;
  constant BPY       : integer := 16;
  constant BRICK_W   : integer := 62;
  constant BRICK_H   : integer := 14;

  type game_state_t is (S_TITLE, S_SERVE, S_PLAY, S_PAUSE, S_DEAD, S_OVER);
  signal state : game_state_t := S_TITLE;

  type step_t is (U_IDLE, U_MOVE, U_PADDLE, U_BRICK);
  signal ustep : step_t := U_IDLE;

  signal pad_x : unsigned(9 downto 0) := to_unsigned(288, 10);
  signal bx, by : signed(W-1 downto 0) := (others => '0');
  signal vx, vy : signed(W-1 downto 0) := (others => '0');
  signal brick_reg : std_logic_vector(49 downto 0) := (others => '1');
  signal s_dig4, s_dig3, s_dig2, s_dig1, s_dig0 : unsigned(3 downto 0) := (others => '0');
  signal lives_reg : unsigned(2 downto 0) := "011";
  signal dead_cnt : unsigned(5 downto 0) := (others => '0');
  signal launch_prev : std_logic := '0';

  signal nbx, nby : signed(W-1 downto 0) := (others => '0');
  signal nvx, nvy : signed(W-1 downto 0) := (others => '0');

  -- Trail: 3 previous ball positions (integer pixels)
  signal t1x, t1y, t2x, t2y, t3x, t3y : unsigned(9 downto 0) := (others => '0');

begin

  paddle_x   <= pad_x;
  ball_x     <= unsigned(bx(FRAC+9 downto FRAC));
  ball_y     <= unsigned(by(FRAC+9 downto FRAC));
  trail1_x   <= t1x; trail1_y <= t1y;
  trail2_x   <= t2x; trail2_y <= t2y;
  trail3_x   <= t3x; trail3_y <= t3y;
  bricks     <= brick_reg;
  score_dig4 <= s_dig4;
  score_dig3 <= s_dig3;
  score_dig2 <= s_dig2;
  score_dig1 <= s_dig1;
  score_dig0 <= s_dig0;
  lives      <= lives_reg;
  show_title <= '1' when state = S_TITLE else '0';
  show_over  <= '1' when state = S_OVER else '0';
  show_pause <= '1' when state = S_PAUSE else '0';

  process(clk)
    variable tmp_bx, tmp_by : signed(W-1 downto 0);
    variable tmp_vx, tmp_vy : signed(W-1 downto 0);
    variable bix, biy : integer range 0 to 1023;
    variable bcx, bcy : integer range 0 to 1023;
    variable col_v, row_v : integer range 0 to 15;
    variable brick_idx : integer range 0 to 63;
    variable local_x, local_y : integer range 0 to 63;
  begin
    if rising_edge(clk) then
      if rst = '1' then
        state <= S_TITLE; ustep <= U_IDLE;
        pad_x <= to_unsigned(288, 10);
        bx <= (others => '0'); by <= (others => '0');
        vx <= (others => '0'); vy <= (others => '0');
        nbx <= (others => '0'); nby <= (others => '0');
        nvx <= (others => '0'); nvy <= (others => '0');
        brick_reg <= (others => '1');
        s_dig4 <= (others => '0'); s_dig3 <= (others => '0');
        s_dig2 <= (others => '0'); s_dig1 <= (others => '0');
        s_dig0 <= (others => '0');
        lives_reg <= "011"; dead_cnt <= (others => '0');
        launch_prev <= '0';
      else
        case ustep is
          when U_IDLE =>
            if frame_tick = '1' then
              if state = S_SERVE or state = S_PLAY then
                if btn_left = '1' then
                  if pad_x >= PAD_SPEED then
                    pad_x <= pad_x - PAD_SPEED;
                  else
                    pad_x <= (others => '0');
                  end if;
                end if;
                if btn_right = '1' then
                  if pad_x + PADDLE_W + PAD_SPEED <= SCREEN_W then
                    pad_x <= pad_x + PAD_SPEED;
                  else
                    pad_x <= to_unsigned(SCREEN_W - PADDLE_W, 10);
                  end if;
                end if;
              end if;

              case state is
                when S_TITLE =>
                  if btn_launch = '1' then
                    state <= S_SERVE;
                    brick_reg <= (others => '1');
                    s_dig4 <= (others => '0'); s_dig3 <= (others => '0');
                    s_dig2 <= (others => '0'); s_dig1 <= (others => '0');
                    s_dig0 <= (others => '0');
                    lives_reg <= "011";
                    pad_x <= to_unsigned(288, 10);
                  end if;

                when S_SERVE =>
                  bx <= to_signed((to_integer(pad_x) + PADDLE_W/2 - BALL_SIZE/2) * (2**FRAC), W);
                  by <= to_signed((PADDLE_Y - BALL_SIZE) * (2**FRAC), W);
                  vx <= (others => '0'); vy <= (others => '0');
                  if btn_launch = '1' then
                    vx <= to_signed(2 * (2**FRAC), W);
                    vy <= to_signed(-3 * (2**FRAC), W);
                    state <= S_PLAY;
                  end if;

                when S_PLAY =>
                  if btn_launch = '1' and launch_prev = '0' then
                    state <= S_PAUSE;
                  else
                    ustep <= U_MOVE;
                  end if;

                when S_PAUSE =>
                  if btn_launch = '1' and launch_prev = '0' then
                    state <= S_PLAY;
                  end if;

                when S_DEAD =>
                  dead_cnt <= dead_cnt + 1;
                  if dead_cnt = 60 then
                    state <= S_SERVE;
                  end if;

                when S_OVER =>
                  if btn_launch = '1' then
                    state <= S_TITLE;
                  end if;
              end case;
              launch_prev <= btn_launch;
            end if;

          when U_MOVE =>
            tmp_vx := vx; tmp_vy := vy;
            tmp_bx := bx + vx;
            tmp_by := by + vy;

            -- Left wall
            if tmp_bx < 0 then
              tmp_bx := (others => '0'); tmp_vx := -tmp_vx;
            end if;
            -- Right wall
            bix := to_integer(unsigned(tmp_bx(FRAC+9 downto FRAC)));
            if bix + BALL_SIZE >= SCREEN_W then
              tmp_bx := to_signed((SCREEN_W - BALL_SIZE) * (2**FRAC), W);
              tmp_vx := -tmp_vx;
            end if;
            -- Top wall
            if tmp_by < 0 then
              tmp_by := (others => '0'); tmp_vy := -tmp_vy;
            end if;

            nbx <= tmp_bx; nby <= tmp_by;
            nvx <= tmp_vx; nvy <= tmp_vy;
            ustep <= U_PADDLE;

          when U_PADDLE =>
            bix := to_integer(unsigned(nbx(FRAC+9 downto FRAC)));
            biy := to_integer(unsigned(nby(FRAC+9 downto FRAC)));
            tmp_vx := nvx; tmp_vy := nvy;
            tmp_by := nby;

            if biy + BALL_SIZE >= PADDLE_Y and biy + BALL_SIZE < PADDLE_Y + 8 then
              if bix + BALL_SIZE > to_integer(pad_x) and bix < to_integer(pad_x) + PADDLE_W then
                tmp_by := to_signed((PADDLE_Y - BALL_SIZE) * (2**FRAC), W);
                tmp_vy := -nvy;
                bcx := bix + BALL_SIZE/2;
                if bcx < to_integer(pad_x) + PADDLE_W/4 then
                  tmp_vx := to_signed(-3 * (2**FRAC), W);
                elsif bcx < to_integer(pad_x) + PADDLE_W/2 then
                  tmp_vx := to_signed(-1 * (2**FRAC), W);
                elsif bcx < to_integer(pad_x) + 3*PADDLE_W/4 then
                  tmp_vx := to_signed(1 * (2**FRAC), W);
                else
                  tmp_vx := to_signed(3 * (2**FRAC), W);
                end if;
              end if;
            end if;

            if biy >= SCREEN_H then
              lives_reg <= lives_reg - 1;
              if lives_reg = 1 then
                state <= S_OVER;
              else
                state <= S_DEAD;
                dead_cnt <= (others => '0');
              end if;
              ustep <= U_IDLE;
            else
              nby <= tmp_by;
              nvx <= tmp_vx; nvy <= tmp_vy;
              ustep <= U_BRICK;
            end if;

          when U_BRICK =>
            bix := to_integer(unsigned(nbx(FRAC+9 downto FRAC)));
            biy := to_integer(unsigned(nby(FRAC+9 downto FRAC)));
            bcx := bix + BALL_SIZE/2;
            bcy := biy + BALL_SIZE/2;
            tmp_vy := nvy;

            if bcy >= BRICK_TOP and bcy < BRICK_TOP + BRICK_ROWS * BPY then
              row_v := to_integer(to_unsigned(bcy - BRICK_TOP, 10)(9 downto 4));
              col_v := to_integer(to_unsigned(bcx, 10)(9 downto 6));
              local_x := to_integer(to_unsigned(bcx, 10)(5 downto 0));
              local_y := to_integer(to_unsigned(bcy - BRICK_TOP, 10)(3 downto 0));

              if col_v < BRICK_COLS and row_v < BRICK_ROWS then
                brick_idx := to_integer(to_unsigned(row_v, 4) & "000")
                           + to_integer('0' & to_unsigned(row_v, 4) & '0')
                           + col_v;
                if brick_reg(brick_idx) = '1' and local_x < BRICK_W and local_y < BRICK_H then
                  brick_reg(brick_idx) <= '0';
                  tmp_vy := -nvy;
                  if s_dig1 = 9 then
                    s_dig1 <= (others => '0');
                    if s_dig2 = 9 then
                      s_dig2 <= (others => '0');
                      if s_dig3 = 9 then
                        s_dig3 <= (others => '0');
                        s_dig4 <= s_dig4 + 1;
                      else
                        s_dig3 <= s_dig3 + 1;
                      end if;
                    else
                      s_dig2 <= s_dig2 + 1;
                    end if;
                  else
                    s_dig1 <= s_dig1 + 1;
                  end if;
                end if;
              end if;
            end if;

            if brick_reg = (brick_reg'range => '0') then
              brick_reg <= (others => '1');
              state <= S_SERVE;
            end if;

            -- Shift trail (old ball pos -> trail1 -> trail2 -> trail3)
            t3x <= t2x; t3y <= t2y;
            t2x <= t1x; t2y <= t1y;
            t1x <= unsigned(bx(FRAC+9 downto FRAC));
            t1y <= unsigned(by(FRAC+9 downto FRAC));

            bx <= nbx; by <= nby;
            vx <= nvx; vy <= tmp_vy;
            ustep <= U_IDLE;

        end case;
      end if;
    end if;
  end process;

end architecture rtl;
