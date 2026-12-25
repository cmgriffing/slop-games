#ifndef ROSTER_H
#define ROSTER_H
#include "desk.h"
// Ability, tools and consistency use tenths. Token lots are 100 tokens.
typedef struct {
  const char *name, *media;
  U family, price, rate, tps, tools, steady, io, levels;
  U skill[6];
} Model;
static const Model models[] = {
    {"GPT-5 NANO", "IMAGE IN", 0, 0, 3, 45, 45, 57, 1, 4, {45, 39, 32, 39, 0, 0}},
    {"GPT-5 MINI", "IMAGE IN", 0, 28, 4, 61, 71, 75, 1, 4, {71, 68, 57, 68, 0, 0}},
    {"FLASH IMAGE", "IMAGE IN+OUT", 1, 34, 5, 48, 48, 76, 3, 1, {33, 54, 85, 87, 0, 0}},
    {"GEMINI 3 FL", "IMG AUD VID IN", 1, 47, 5, 69, 77, 77, 21, 4, {72, 83, 73, 74, 74, 83}},
    {"GPT AUDIO", "AUDIO IN+OUT", 0, 54, 5, 53, 61, 82, 12, 1, {44, 65, 48, 0, 89, 0}},
    {"SONNET 4.5", "IMAGE IN", 2, 66, 6, 65, 94, 91, 1, 2, {95, 89, 93, 80, 0, 0}},
    {"OMNI 1.1 FL", "VID I/O IMG IN", 1, 80, 7, 55, 75, 83, 49, 3, {65, 72, 85, 79, 0, 97}},
    {"GPT-5.2", "IMAGE IN", 0, 104, 8, 84, 96, 94, 1, 5, {98, 96, 90, 93, 0, 0}}};
static const char *const providers[] = {"OPENAI", "GOOGLE", "ANTHROPIC"};
static const char *const skills[] = {"NO SKILL",   "SPEC DRIVEN",   "SUBAGENTS",
                                     "WEB SEARCH", "DESIGN SYSTEM", "DOCUMENTATION"};
static const char *const effects[] = {"NORMAL COST",    "STEADIER OUTPUT", "FASTER, RISKIER",
                                      "MORE KNOWLEDGE", "BETTER DESIGN",   "STRONGER CODE"};
static const U premiums[] = {0, 25, 60, 30, 25, 20};
static const char *const districts[] = {"MISSION",     "SOMA",      "SOUTH BEACH",
                                        "GOLDEN PARK", "JAPANTOWN", "PIER 39"};
#endif
