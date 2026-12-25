#pragma bank 255
#include "desk.h"
#include "desk_art.h"
#include "interrupts.h"
#include <rand.h>
#define INK RGB(3, 4, 9)
#define IVORY RGB(31, 30, 26)
#define SEA RGB(10, 29, 24)
#define SUN RGB(31, 24, 10)
#define PINK RGB(31, 12, 12)
static const palette_color_t colors[] = {INK,
                                         RGB(7, 10, 16),
                                         SEA,
                                         IVORY,
                                         SEA,
                                         IVORY,
                                         RGB(6, 15, 17),
                                         INK,
                                         SUN,
                                         IVORY,
                                         RGB(19, 8, 4),
                                         INK,
                                         RGB(26, 5, 9),
                                         IVORY,
                                         SUN,
                                         RGB(31, 31, 29),
                                         INK,
                                         INK,
                                         INK,
                                         RGB(15, 18, 22),
                                         IVORY,
                                         RGB(31, 24, 14),
                                         RGB(28, 9, 8),
                                         INK,
                                         INK,
                                         INK,
                                         RGB(8, 18, 20),
                                         SEA,
                                         RGB(8, 7, 16),
                                         RGB(31, 24, 16),
                                         RGB(15, 13, 27),
                                         IVORY};
void desk_wait(U n) BANKED {
  while (n--)
    vsync();
}
void beep(U pitch) BANKED {
  NR52_REG = 0x80;
  NR50_REG = 0x77;
  NR51_REG |= 0x22;
  NR21_REG = 0x82;
  NR22_REG = 0x82;
  NR23_REG = pitch;
  NR24_REG = 0x86;
}
U key(void) BANKED {
  U k;
  while (joypad())
    vsync();
  do {
    vsync();
    k = joypad();
  } while (!k);
  beep(k & J_B ? 28 : 160);
  return k;
}
U cycle(U v, U n, U k) BANKED {
  if (k & (J_UP | J_LEFT))
    return v ? v - 1 : n - 1;
  if (k & (J_DOWN | J_RIGHT))
    return (v + 1 == n) ? 0 : v + 1;
  return v;
}
U countbits(W mask) BANKED {
  U n = 0;
  while (mask) {
    n += mask & 1;
    mask >>= 1;
  }
  return n;
}
U plan(U f) BANKED { return VM_GLOBAL(f == 0 ? VAR_OPEN : (f == 1 ? VAR_GOOGLE : VAR_CLAUDE)); }
void setplan(U f, U value) BANKED {
  VM_GLOBAL(f == 0 ? VAR_OPEN : (f == 1 ? VAR_GOOGLE : VAR_CLAUDE)) = value;
}
void screen(void) BANKED {
  VBK_REG = 0;
  fill_bkg_rect(0, 0, 20, 18, 32);
  VBK_REG = 1;
  fill_bkg_rect(0, 0, 20, 18, 0);
  VBK_REG = 0;
}
void band(U y, U p) BANKED {
  fill_bkg_rect(0, y, 20, 1, 32);
  VBK_REG = 1;
  fill_bkg_rect(0, y, 20, 1, p);
  VBK_REG = 0;
}
void number(U x, U y, W v, U p) BANKED {
  char s[6];
  U i = 5;
  s[5] = 0;
  do {
    s[--i] = '0' + v % 10;
    v /= 10;
  } while (v);
  txt(x, y, s + i, p);
}
void rating(U x, U y, U v) BANKED {
  number(x, y, v / 10, NAVY);
  if (v < 100) {
    txt(x + 1, y, ".", NAVY);
    number(x + 2, y, v % 10, NAVY);
  }
}
void bar(U y, U pct, U p) BANKED {
  U n = pct / 10;
  txt(1, y, "----------", DIM);
  if (n) {
    VBK_REG = 1;
    fill_bkg_rect(1, y, n, 1, p);
    VBK_REG = 0;
  }
  number(13, y, pct, NAVY);
  txt(16, y, "%", NAVY);
}
static void art(U x, U y, U w, U tile, U p) {
  U i, j;
  for (i = 0; i < w; i++)
    for (j = 0; j < w; j++)
      set_bkg_tile_xy(x + j, y + i, tile++);
  VBK_REG = 1;
  fill_bkg_rect(x, y, w, w, p);
  VBK_REG = 0;
}
void face(U id) BANKED {
  set_bkg_data(96, 16, faces + ((W)id << 8));
  art(15, 1, 4, 96, PAPER);
}
void badge(U id) BANKED {
  set_bkg_data(112, 9, marks + (W)id * 144);
  art(15, 2, 3, 112, MINT);
}
void setup_ui(void) BANKED {
  hide_sprites = 1;
  HIDE_SPRITES;
  VBK_REG = 0;
  screen();
  set_bkg_data(32, 64, alphabet);
  set_bkg_palette(0, 8, colors);
}
void contract(SCRIPT_CTX *THIS) OLDCALL BANKED {
  THIS;
  BROKE = 0;
  setup_ui();
  initrand(DIV_REG + sys_time);
  if (JOB)
    encounter();
  else
    shop();
  while (joypad())
    vsync();
  screen();
  hide_sprites = 0;
}
