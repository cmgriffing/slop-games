#ifndef DESK_H
#define DESK_H
#include "vm.h"
#include "data/game_globals.h"
#include <gb/cgb.h>
#include <string.h>
typedef unsigned char U;
typedef unsigned int W;
#define CASH VM_GLOBAL(VAR_CASH)
#define PARTY VM_GLOBAL(VAR_PARTY)
#define ROSTER VM_GLOBAL(VAR_ROSTER)
#define SKILLS VM_GLOBAL(VAR_SKILLS)
#define WINS VM_GLOBAL(VAR_WINS)
#define JOB VM_GLOBAL(VAR_JOB)
#define DIST VM_GLOBAL(VAR_DISTRICT)
#define BROKE VM_GLOBAL(VAR_BROKE)
#define BIT(i) (1u << (i))
#define HAS(m, i) ((m) & BIT(i))
#define IN_IMG 1
#define OUT_IMG 2
#define IN_AUD 4
#define OUT_AUD 8
#define IN_VID 16
#define OUT_VID 32
#define CODE 0
#define KNOW 1
#define DESIGN 2
#define IMAGE 3
#define AUDIO 4
#define VIDEO 5
#define NAVY 0
#define MINT 1
#define GOLD 2
#define RED 3
#define DIM 4
#define PAPER 5
#define CYAN 6
#define GRAPE 7
void setup_ui(void) BANKED;
void badge(U id) BANKED;
void face(U id) BANKED;
void beep(U pitch) BANKED;
void shop(void) BANKED;
void encounter(void) BANKED;
void screen(void) BANKED;
void bar(U y, U pct, U p) BANKED;
void desk_wait(U n) BANKED;
U key(void) BANKED;
U cycle(U v, U n, U k) BANKED;
U countbits(W mask) BANKED;
U plan(U family) BANKED;
void setplan(U family, U value) BANKED;
void band(U y, U p) BANKED;
void number(U x, U y, W v, U p) BANKED;
void rating(U x, U y, U v) BANKED;
// Pointers to labels live in the caller's switchable ROM bank.
static void txt(U x, U y, const char *s, U p) {
  U len = 0;
  while (s[len] && x + len < 20)
    ++len;
  if (!len || y >= 18)
    return;
  set_bkg_tiles(x, y, len, 1, (const U *)s);
  VBK_REG = 1;
  fill_bkg_rect(x, y, len, 1, p);
  VBK_REG = 0;
}
static void row(U y, const char *s, U p) {
  band(y, p);
  txt(1, y, s, p);
}
static void note(const char *a, const char *b) {
  row(15, a, RED);
  row(16, b, RED);
  key();
}
static void title(const char *s) {
  screen();
  row(0, s, MINT);
  txt(13, 0, "$", MINT);
  number(14, 0, CASH, MINT);
}
#endif
