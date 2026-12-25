#ifndef BRIEFS_H
#define BRIEFS_H
#include "roster.h"
typedef struct {
  const char *title;
  U io, scope, temper;
  U difficulty[6];
} Task;
typedef struct {
  const char *name, *role, *quote;
  U first, count, payout, opponent, budget;
} Client;
static const Client clients[] = {{"LUZ", "TAQUERIA", "LUNCH IS AT NOON!", 0, 1, 26, 0, 0},
                                 {"NICO", "FREELANCER", "MY CSS IS HAUNTED.", 1, 2, 54, 0, 0},
                                 {"IVY", "RANGER", "FOG ATE THE SIGNS.", 3, 1, 55, 0, 0},
                                 {"OMAR", "PARKS PM", "MAKE IT BLOOM.", 4, 2, 84, 0, 0},
                                 {"JIN", "STARTUP PM", "DEMO IN AN HOUR.", 6, 2, 88, 0, 0},
                                 {"RAE", "CLOUD LEAD", "FIND THE LEAK.", 8, 2, 99, 0, 0},
                                 {"SOL", "RADIO HOST", "WE ARE ON AIR!", 10, 1, 85, 0, 0},
                                 {"BEA", "AUDIO LEAD", "GIVE IT A VOICE.", 11, 2, 119, 0, 0},
                                 {"KIT", "FILM EDITOR", "CUT BEFORE DAWN.", 13, 2, 135, 0, 0},
                                 {"UMA", "STUDIO HEAD", "ROLL THE CREDITS.", 15, 2, 158, 0, 0},
                                 {"DEX", "DEV RIVAL", "I RENT THE BEST.", 17, 2, 165, 7, 72},
                                 {"ADA", "BAY CHAMP", "I BUILT THIS JAM.", 19, 3, 200, 5, 180}};
static const Task tasks[] = {{"BUILD A TACO SITE", 0, 2, 23, {42, 0, 18, 0, 0, 0}},
                             {"FIX THE NAV BAR", 0, 2, 28, {44, 0, 21, 0, 0, 0}},
                             {"STYLE A DASHBOARD", 0, 2, 32, {21, 0, 51, 0, 0, 0}},
                             {"READ A TRAIL MAP", IN_IMG, 3, 35, {0, 26, 0, 50, 0, 0}},
                             {"DRAW A PARK LOGO", OUT_IMG, 3, 40, {0, 0, 35, 51, 0, 0}},
                             {"PAINT A BROCHURE", OUT_IMG, 4, 45, {0, 0, 42, 52, 0, 0}},
                             {"DESIGN AN INBOX", 0, 4, 52, {27, 0, 67, 0, 0, 0}},
                             {"WIRE THE BACKEND", 0, 4, 47, {75, 24, 0, 0, 0, 0}},
                             {"AUDIT A TRACE", 0, 5, 55, {45, 46, 0, 0, 0, 0}},
                             {"PATCH THE CACHE", 0, 5, 62, {80, 25, 0, 0, 0, 0}},
                             {"LOG A RADIO CALL", IN_AUD, 5, 57, {0, 26, 0, 0, 65, 0}},
                             {"READ A VOICEMAIL", IN_AUD, 4, 60, {0, 30, 0, 0, 62, 0}},
                             {"VOICE A STATION ID", OUT_AUD, 5, 58, {0, 0, 23, 0, 76, 0}},
                             {"TAG A SURF CLIP", IN_VID, 5, 62, {0, 22, 0, 0, 0, 79}},
                             {"FIND JUMP CUTS", IN_VID, 5, 68, {0, 0, 28, 0, 0, 77}},
                             {"MAKE A BAY TEASER", OUT_VID, 5, 66, {0, 0, 35, 0, 0, 74}},
                             {"ANIMATE THE FOG", OUT_VID, 6, 71, {0, 0, 34, 0, 0, 81}},
                             {"BUILD LIVE CHAT", 0, 6, 65, {79, 18, 25, 0, 0, 0}},
                             {"PATCH A RACE BUG", 0, 6, 74, {90, 34, 0, 0, 0, 0}},
                             {"DESIGN A GAME", 0, 6, 74, {40, 0, 84, 0, 0, 0}},
                             {"CODE THE ENGINE", 0, 7, 78, {92, 32, 0, 0, 0, 0}},
                             {"SHIP THE ROM", 0, 7, 83, {83, 39, 19, 0, 0, 0}}};
static const char *need(U io) {
  switch (io) {
  case IN_IMG:
    return "IMAGE IN";
  case OUT_IMG:
    return "IMAGE OUT";
  case IN_AUD:
    return "AUDIO IN";
  case OUT_AUD:
    return "AUDIO OUT";
  case IN_VID:
    return "VIDEO IN";
  case OUT_VID:
    return "VIDEO OUT";
  default:
    return "TEXT";
  }
}
#endif
