#pragma bank 255
#include "briefs.h"
#include <rand.h>
// The encounter owns all transient work and provider usage. Only GB Studio
// globals survive a scene change. No turn can write directly to cartridge RAM.
static const Client *client;
static const Task *task;
static U idx, phase, team[4], size, slots[3], picked, effort, perk, enemyCash, paid;
static W goal, work, enemyWork;
static const char *const tier[] = {"MINIMAL", "LOW",      "MEDIUM",   "HIGH",
                                   "XHIGH",   "STANDARD", "EXTENDED", "NONE"};
static const U route[] = {0, 3, 1, 4, 5, 2};
static const U lots[] = {10, 20, 30, 50, 70, 30, 50, 10};
static const U power[] = {10, 18, 26, 37, 46, 26, 40, 10};
static const U effortMap[8][5] = {{0, 1, 2, 3, 0}, {0, 1, 2, 3, 0}, {5, 0, 0, 0, 0},
                                  {0, 1, 2, 3, 0}, {5, 0, 0, 0, 0}, {5, 6, 0, 0, 0},
                                  {1, 2, 3, 0, 0}, {7, 1, 2, 3, 4}};
static U fits(U m) { return (models[m].io & task->io) == task->io; }
static U pct(W value) {
  return value >= goal ? 100 : (U)(((unsigned long)value * 100u) / goal);
}
static U amount(U m, U e, U s) {
  U scale = 100 + premiums[s];
  if (s)
    scale += 8 - models[m].tools / 7;
  return ((W)lots[effortMap[m][e]] * scale + 99) / 100;
}
static U price(U m, U tokens) {
  U left = slots[models[m].family];
  return tokens <= left ? 0 : ((W)(tokens - left) * models[m].rate + 9) / 10;
}
static W difficulty(void) {
  W sum = 0;
  for (U i = 0; i < 6; i++)
    sum += task->difficulty[i];
  return sum * task->scope * 2;
}
// Weighted skill match, throughput, diminishing effort returns and variance.
// A failed call still burns tokens. Scale intermediates before multiplying.
static W resolve(U m, U e, U s) {
  const Model *a = &models[m];
  W weighted = 0, total = 0, ability, speed = a->tps, steady = a->steady;
  U bonus = 12 + a->tools / 3, i;
  for (i = 0; i < 6; i++) {
    weighted += (W)a->skill[i] * task->difficulty[i];
    total += task->difficulty[i];
  }
  ability = weighted / total;
  if (s == 1)
    steady = steady * (100u + bonus) / 100u;
  if (s == 2) {
    speed = speed * (145 + bonus) / 100;
    steady = steady * (55 + a->tools / 4) / 100;
  }
  if (s >= 3) {
    i = s == 3 ? KNOW : (s == 4 ? DESIGN : CODE);
    ability += (W)a->skill[i] * bonus / 100 * task->difficulty[i] / total;
  }
  if (steady > 100)
    steady = 100;
  if (rand() % 100 < (100 - steady) / 3 + task->temper / 8)
    return 0;
  W result = (ability * speed / 20) * power[effortMap[m][e]] / 10;
  U swing = 10 + (100 - steady) / 4 + task->temper / 6;
  return (W)((unsigned long)result * (100 - swing + rand() % (2 * swing + 1)) /
             (100 + rand() % (1 + task->temper / 3)));
}
static const char *const focusNames[] = {"CODE", "KNOW", "DESIGN", "IMAGE", "AUDIO", "VIDEO"};
static void heading(void) {
  U best = 0;
  for (U t = 1; t < 6; t++)
    if (task->difficulty[t] > task->difficulty[best])
      best = t;
  title(client->name);
  face(idx);
  txt(1, 2, client->role, CYAN);
  txt(1, 3, "TASK", DIM);
  number(6, 3, phase + 1, NAVY);
  txt(7, 3, "/", DIM);
  number(8, 3, client->count, NAVY);
  txt(1, 4, "SCOPE", DIM);
  number(7, 4, task->scope, GOLD);
  txt(9, 4, "/7", DIM);
  row(5, task->title, GRAPE);
  bar(6, pct(work), MINT);
  if (client->budget) {
    txt(1, 7, "FOE", GOLD);
    number(5, 7, pct(enemyWork), NAVY);
    txt(8, 7, "%", NAVY);
    txt(10, 7, "$", DIM);
    number(11, 7, enemyCash, NAVY);
  } else {
    txt(1, 7, need(task->io), CYAN);
    txt(12, 7, focusNames[best], DIM);
  }
}
static U brief(void) {
  U j, i, k;
  for (j = 0; j < client->count; j++) {
    task = tasks + client->first + j;
    for (i = 0; i < size && !fits(team[i]); i++)
      ;
    if (i == size) {
      phase = j;
      heading();
      row(9, "TEAM NEEDS", RED);
      row(10, need(task->io), RED);
      txt(1, 12, "START > MODELS", NAVY);
      txt(1, 13, "BUY OR EQUIP ONE.", NAVY);
      row(17, "A BACK", GRAPE);
      key();
      return 0;
    }
  }
  task = tasks + client->first;
  heading();
  if (idx && !HAS(WINS, idx - 1)) {
    row(9, "CLEAR THIS FIRST", RED);
    row(11, clients[idx - 1].name, GOLD);
    row(12, districts[route[(idx - 1) / 2]], GRAPE);
    row(17, "A BACK", DIM);
    key();
    return 0;
  }
  txt(1, 9, client->quote, NAVY);
  txt(1, 11, HAS(WINS, idx) ? "REPLAY $" : "PAYOUT $", DIM);
  number(9, 11, paid, CYAN);
  if (client->budget) {
    txt(1, 13, "VS", DIM);
    txt(4, 13, models[client->opponent].name, GOLD);
    txt(1, 14, "WIN EACH SPRINT.", DIM);
    txt(1, 15, "LOSS FEE $15", DIM);
  } else
    txt(1, 13, "MISSES COST CASH.", DIM);
  row(17, "A TAKE     B LEAVE", MINT);
  do {
    k = key();
  } while (!(k & (J_A | J_B)));
  return k & J_A;
}
static void quote(U m, U e, U s) {
  U f = models[m].family, n = amount(m, e, s), cost = price(m, n),
    p = cost && plan(f) ? RED : (cost ? GOLD : MINT);
  row(14, "TOKENS", GRAPE);
  number(8, 14, (W)n * 10, GRAPE);
  row(15, plan(f) ? "PLAN LEFT" : "PAY AS YOU GO", DIM);
  if (plan(f))
    number(12, 15, (W)slots[f] * 10, DIM);
  if (cost > CASH)
    p = RED;
  row(16,
      cost > CASH ? "BUST! API$"
      : cost      ? (plan(f) ? "OVER API $" : "API $")
                  : "COVERED  $",
      p);
  number(cost && !plan(f) && cost <= CASH ? 6 : 11, 16, cost, p);
}
static void bust(void);
static U choose(void) {
  U stage = 0, k, i, m, p, j;
  effort = perk = 0;
  while (!fits(team[picked]))
    picked = cycle(picked, size, J_DOWN);
  for (;;) {
    m = team[picked];
    heading();
    if (stage == 0) {
      row(8, "MODEL      API/100", GRAPE);
      for (i = 0; i < size; i++) {
        j = team[i];
        p = !fits(j) ? DIM : (picked == i ? MINT : NAVY);
        row(i + 9, !fits(j) ? "X" : (picked == i ? ">" : " "), p);
        txt(3, i + 9, models[j].name, p);
        number(17, i + 9, models[j].rate, p);
      }
      row(13, "MINIMUM CALL", DIM);
      quote(m, 0, 0);
      row(17, "A PICK     B QUIT", GRAPE);
    } else if (stage == 1) {
      row(8, "EFFORT     TOKENS", GRAPE);
      for (i = 0; i < models[m].levels; i++) {
        p = effort == i ? MINT : NAVY;
        row(i + 9, tier[effortMap[m][i]], p);
        number(14, i + 9, (W)lots[effortMap[m][i]] * 10, p);
      }
      quote(m, effort, 0);
      row(17, SKILLS ? "A SKILLS    B BACK" : "A RUN       B BACK", GRAPE);
    } else {
      row(9, "< PICK A SKILL >", DIM);
      row(11, skills[perk], MINT);
      row(12, effects[perk], NAVY);
      quote(m, effort, perk);
      row(17, "A RUN       B BACK", GRAPE);
    }
    k = key();
    if (k & J_B) {
      if (!stage) {
        if (!CASH)
          bust();
        return 0;
      }
      stage--;
      perk = 0;
      continue;
    }
    if (k & J_A) {
      if (stage == 0) {
        stage = 1;
        effort = 0;
        continue;
      }
      if (stage == 1 && SKILLS) {
        stage = 2;
        continue;
      }
      return 1;
    }
    if (!(k & (J_UP | J_DOWN | J_LEFT | J_RIGHT)))
      continue;
    if (stage == 0) {
      do {
        picked = cycle(picked, size, k);
      } while (!fits(team[picked]));
    } else if (stage == 1)
      effort = cycle(effort, models[m].levels, k);
    else {
      do {
        perk = cycle(perk, 6, k);
      } while (perk && !HAS(SKILLS, perk));
    }
  }
}
static void bust(void) {
  CASH = 0;
  BROKE = 1;
  beep(4);
  title("BANKRUPT");
  face(idx);
  txt(1, 3, client->name, CYAN);
  row(6, "OUT OF CASH", RED);
  txt(1, 9, "THE API CUT OUT.", NAVY);
  txt(1, 11, "UNSAVED WORK LOST.", DIM);
  row(15, "ROLLING BACK...", GRAPE);
  row(17, "A RETURN", DIM);
  key();
}
static U turn(void) {
  U m = team[picked], f = models[m].family, n = amount(m, effort, perk), cost = price(m, n), i,
    prior = pct(work);
  W delta;
  if (cost > CASH) {
    bust();
    return 0;
  }
  CASH -= cost;
  slots[f] = slots[f] > n ? slots[f] - n : 0;
  heading();
  row(10, models[m].name, CYAN);
  row(12, "PROMPTING", GRAPE);
  for (i = 0; i < 5; i++) {
    txt(11 + i, 12, ">", MINT);
    desk_wait(5);
  }
  delta = resolve(m, effort, perk);
  work += delta;
  if (!delta) {
    for (i = 0; i < 3; i++) {
      row(12, "X  CALL FAILED  X", RED);
      beep(12);
      desk_wait(6);
      band(12, 0);
      desk_wait(4);
    }
  } else {
    row(12, "OUTPUT RECEIVED", MINT);
    beep(230);
    while (prior + 5 < pct(work)) {
      prior += 5;
      bar(6, prior, MINT);
      desk_wait(1);
    }
    bar(6, pct(work), MINT);
  }
  if (client->budget) {
    U enemy = client->opponent, fee = models[enemy].rate * 3;
    if (enemyCash >= fee) {
      enemyCash -= fee;
      enemyWork += resolve(enemy, enemy == 7 ? 2 : 0, 0);
    }
    row(8, "RIVAL", GRAPE);
    bar(9, pct(enemyWork), GOLD);
  }
  desk_wait(22);
  if (work >= goal)
    return 1;
  if (!CASH && !slots[0] && !slots[1] && !slots[2]) {
    bust();
    return 0;
  }
  if (enemyWork >= goal) {
    if (CASH <= 15) {
      bust();
      return 0;
    }
    CASH -= 15;
    note("RIVAL SHIPPED IT.", "LOST $15 ENTRY.");
    return 0;
  }
  return 1;
}
void encounter(void) BANKED {
  U i;
  idx = JOB - 1;
  client = &clients[idx];
  size = phase = picked = 0;
  work = enemyWork = 0;
  goal = 1;
  enemyCash = client->budget;
  paid = HAS(WINS, idx) ? client->payout * 3 / 4 : client->payout;
  for (i = 0; i < 8; i++)
    if (HAS(PARTY, i) && size < 4)
      team[size++] = i;
  for (i = 0; i < 3; i++)
    slots[i] = plan(i) == 2 ? 100 : plan(i) ? 40 : 0;
  if (!size || !brief())
    return;
  for (phase = 0; phase < client->count; phase++) {
    task = &tasks[client->first + phase];
    work = enemyWork = 0;
    goal = difficulty();
    while (work < goal) {
      if (!choose() || !turn())
        return;
    }
    if (phase + 1 < client->count) {
      if (!CASH && !slots[0] && !slots[1] && !slots[2]) {
        bust();
        return;
      }
      row(12, "DONE! NEXT BRIEF", MINT);
      desk_wait(35);
    }
  }
  CASH = CASH > 30000 - paid ? 30000 : CASH + paid;
  WINS |= BIT(idx);
  title("SHIPPED");
  face(idx);
  txt(1, 2, client->name, CYAN);
  txt(1, 4, "PAID $", NAVY);
  number(7, 4, paid, GOLD);
  row(6, idx % 2 ? "DISTRICT CLEARED" : "JOB COMPLETE", MINT);
  if (idx < 11) {
    txt(1, 9, "NEXT UP", DIM);
    txt(1, 10, clients[idx + 1].name, CYAN);
    txt(1, 12, districts[route[(idx + 1) / 2]], NAVY);
  } else {
    row(8, "BAY JAM CHAMPION", GOLD);
    txt(1, 10, "RENT IS COVERED.", NAVY);
    txt(1, 12, "MONDAY. FIRST DAY", NAVY);
    txt(1, 13, "AT YOUR OWN STUDIO", CYAN);
  }
  row(17, "A RETURN TO CITY", GRAPE);
  beep(224);
  key();
}
