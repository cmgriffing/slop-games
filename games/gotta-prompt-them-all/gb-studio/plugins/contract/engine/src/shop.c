#pragma bank 255
#include "roster.h"
static U pay(W n) {
  if (CASH < n + 3) {
    note("KEEP $3 FOR API.", "TRY A SMALL GIG.");
    return 0;
  }
  CASH -= n;
  beep(225);
  return 1;
}
static void roster(void) {
  U i = 0, k, f;
  const Model *m;
  for (;;) {
    m = &models[i];
    f = m->family;
    title("MODEL SHOP");
    badge(f);
    txt(1, 2, providers[f], CYAN);
    txt(1, 3, m->name, NAVY);
    txt(1, 4, m->media, DIM);
    txt(1, 6, "$/100", CYAN);
    number(7, 6, m->rate, NAVY);
    txt(10, 6, "TPS", CYAN);
    number(15, 6, m->tps, NAVY);
    txt(1, 8, "CODE", DIM);
    rating(6, 8, m->skill[0]);
    txt(11, 8, "KNOW", DIM);
    rating(16, 8, m->skill[1]);
    txt(1, 9, "TOOL", DIM);
    rating(6, 9, m->tools);
    txt(11, 9, "ART", DIM);
    rating(16, 9, m->skill[2]);
    txt(1, 10, "IMG", DIM);
    rating(6, 10, m->skill[3]);
    txt(11, 10, "AUD", DIM);
    rating(16, 10, m->skill[4]);
    txt(1, 11, "VID", DIM);
    rating(6, 11, m->skill[5]);
    txt(11, 11, "CONS", DIM);
    rating(16, 11, m->steady);
    txt(1, 13, "<", CYAN);
    number(3, 13, i + 1, NAVY);
    txt(4, 13, "/8 >", CYAN);
    txt(10, 13, "TEAM", DIM);
    number(15, 13, countbits(PARTY), NAVY);
    txt(16, 13, "/4", DIM);
    if (!HAS(ROSTER, i)) {
      row(15, "A BUY  $", GOLD);
      number(9, 15, m->price, GOLD);
    } else
      row(15, HAS(PARTY, i) ? "A BENCH MODEL" : "A ADD TO TEAM", MINT);
    row(17, "L/R BROWSE  B BACK", GRAPE);
    k = key();
    if (k & J_B)
      return;
    if (k & J_A) {
      if (!HAS(ROSTER, i)) {
        if (pay(m->price)) {
          ROSTER |= BIT(i);
          if (countbits(PARTY) < 4)
            PARTY |= BIT(i);
          else
            note("MODEL UNLOCKED.", "TEAM FULL. BENCH.");
        }
      } else if (HAS(PARTY, i)) {
        if (countbits(PARTY) > 1)
          PARTY ^= BIT(i);
        else
          note("LAST MODEL.", "ADD ONE FIRST.");
      } else if (countbits(PARTY) < 4)
        PARTY |= BIT(i);
      else
        note("TEAM IS FULL.", "BENCH ONE FIRST.");
    } else
      i = cycle(i, 8, k);
  }
}
static void learn(void) {
  U i = 1, k, c;
  for (;;) {
    title("SKILL SHOP");
    for (c = 1; c <= 5; c++) {
      row(c + 1, skills[c], c == i ? MINT : NAVY);
      if (HAS(SKILLS, c))
        txt(16, c + 1, "OK", c == i ? MINT : CYAN);
    }
    row(9, effects[i], GRAPE);
    txt(1, 11, "BASE TOKENS +", DIM);
    number(14, 11, premiums[i], NAVY);
    txt(16, 11, "%", NAVY);
    txt(1, 12, "TOOLS MODIFY BUFF", DIM);
    row(15, HAS(SKILLS, i) ? "PERMANENTLY OWNED" : "A LEARN  $22", GOLD);
    row(17, "UP/DOWN     B BACK", GRAPE);
    k = key();
    if (k & J_B)
      return;
    if (k & J_A) {
      if (!HAS(SKILLS, i) && pay(22))
        SKILLS |= BIT(i);
    } else
      i = 1 + cycle(i - 1, 5, k);
  }
}
static void plans(void) {
  U i = 0, t = 1, k, p;
  for (;;) {
    p = plan(i);
    title("PLANS");
    badge(i);
    txt(1, 2, providers[i], CYAN);
    txt(1, 4, p == 2 ? "PRO ACTIVE" : p ? "PLUS ACTIVE" : "API ONLY", NAVY);
    row(6, "TOKENS PER BATTLE", GRAPE);
    row(8, "PLUS  400    $42", t == 1 ? MINT : NAVY);
    row(9, "PRO  1000    $88", t == 2 ? MINT : NAVY);
    txt(1, 11, "SHARED BY FAMILY", DIM);
    txt(1, 12, "EXCESS PAYS API", DIM);
    txt(1, 13, "ONE TIME FEE", DIM);
    row(15, t <= p ? "ALREADY COVERED" : "A BUY PLAN", GOLD);
    row(17, "L/R BRAND   B BACK", GRAPE);
    k = key();
    if (k & J_B)
      return;
    if (k & (J_UP | J_DOWN))
      t = 3 - t;
    if (k & (J_LEFT | J_RIGHT))
      i = cycle(i, 3, k);
    if ((k & J_A) && t > p && pay(t == 1 ? 42 : 88))
      setplan(i, t);
  }
}
static void guide(void) {
  U page = 0, k;
  for (;;) {
    title(page ? "FIELD NOTES" : "CITY MAP");
    if (!page) {
      row(2, "PARK  JAPAN  PIER", GRAPE);
      row(3, "  |     |     |", DIM);
      row(4, "HOME  SOMA  BEACH", GRAPE);
      txt(1, 6, "YOU", DIM);
      txt(6, 6, districts[DIST], CYAN);
      txt(1, 8, "1 MISSION  2 PARK", NAVY);
      txt(1, 9, "3 SOMA   4 JAPAN", NAVY);
      txt(1, 10, "5 PIER   6 BEACH", NAVY);
      txt(1, 12, "TWO JOBS PER STOP", DIM);
      txt(1, 13, "BEAT BOTH TO RANK", DIM);
      txt(1, 15, "CLEARED", CYAN);
      number(10, 15, countbits(WINS), NAVY);
      txt(13, 15, "/12", NAVY);
    } else {
      txt(1, 2, "A TALKS. B LEAVES.", NAVY);
      txt(1, 4, "SAVE AT HOME OR", CYAN);
      txt(1, 5, "RED CAFE DOORS.", CYAN);
      txt(1, 7, "TEAM LIMIT IS 4.", NAVY);
      txt(1, 8, "X MEANS BAD FIT.", NAVY);
      txt(1, 10, "REPLAY PAID JOBS", NAVY);
      txt(1, 11, "FOR EXTRA CASH.", NAVY);
      txt(1, 13, "BANKRUPT? RETURN", CYAN);
      txt(1, 14, "TO YOUR LAST SAVE.", CYAN);
    }
    row(17, "L/R PAGE    B BACK", GRAPE);
    k = key();
    if (k & J_B)
      return;
    page = !page;
  }
}
void shop(void) BANKED {
  U i = 0, k;
  for (;;) {
    title("FIELD KIT");
    txt(1, 2, districts[DIST], CYAN);
    txt(1, 4, "JOBS", DIM);
    number(6, 4, countbits(WINS), NAVY);
    txt(9, 4, "/12", NAVY);
    txt(1, 5, "TEAM", DIM);
    number(6, 5, countbits(PARTY), NAVY);
    txt(9, 5, "/4", NAVY);
    row(7, "MODELS + PARTY", i == 0 ? MINT : GRAPE);
    row(9, "SKILL SHOP", i == 1 ? MINT : GRAPE);
    row(11, "PROVIDER PLANS", i == 2 ? MINT : GRAPE);
    row(13, "MAP + HELP", i == 3 ? MINT : GRAPE);
    row(17, "A OPEN     B CLOSE", DIM);
    k = key();
    if (k & (J_START | J_B))
      return;
    if (k & J_A) {
      if (!i)
        roster();
      else if (i == 1)
        learn();
      else if (i == 2)
        plans();
      else
        guide();
    } else
      i = cycle(i, 4, k);
  }
}
