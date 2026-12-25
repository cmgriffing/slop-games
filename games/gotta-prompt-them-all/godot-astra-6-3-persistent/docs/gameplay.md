# Life on the Marigold Line

The central question each turn is how much of Kit’s money to risk on progress. A cheap turn can be a fine move with a friendly client. A rival two tasks ahead changes that calculation. All quantities below are game rules for this campaign.

## The route

Each district has seven clients leading to a council trial, two independent side jobs in sequence and three postcards. The second wave of main jobs opens after the first client. The next three open after both of those. Complete the seventh job and reconnect the gold junction to face the council lead. The seven lamps on the council platform track that progress.

The chapter table gives preparation tips without revealing the resolution.

| District | Council or trial | What to prepare |
| --- | --- | --- |
| 01 · Juniper Hill | The Breakfast Club | Cover image input and output. Flash Image 2.5 can do both. |
| 02 · Lantern Row | The Night Market | Get a model that listens. Consider a Solo plan. |
| 03 · Ferry Landing | Harbor Dispatch | Bring video input and a two-way audio model. |
| 04 · Cypress Park | The Seed Library | Practice switching providers. Subagent Orchestration is available. |
| 05 · Mission Color | The Wall Society | Budget for video output. A side job needs music from a picture. |
| 06 · Wave Arcade | The Cabinet League | Keep several media specialists in the active six. |
| 07 · Glass Market | Crest Labs | Prepare for developers racing through the same briefs. |
| 08 · Sutro Heights | Fog Radio | Mix fast audio work with careful coding turns. |
| 09 · Afterlight | The Listening Room | Compare an upgraded model against a larger shared allowance. |
| 10 · Foundry Yard | The Civic Hackathon | Save first. Bring high throughput and a reserve for missed calls. |
| 11 · Meridian Plaza | The Civic Exchange | Watch rival spending. Use small efforts to win ties. |
| 12 · Beacon Point | Founders’ Night | Check every direction on the offer, including video editing. |

Walking east or using the free cable car leads to the next district once its route is open. Earlier districts stay available. A delivery in progress must be handed over before travel. The Journal in the guide records completed jobs, best turns and postcards. You can also revisit your decisions in **Kit → Seal album**.

## Money and checkpoints

- The starting party is gpt-oss-20B and Llama 3.2 3B. Both use pay-as-you-go rates. The initial $14 checkpoint is written at home.
- The exchange charges a license fee once per new model. Purchases must leave at least one cent. Keep enough for a few calls, even if you can afford the license. You can inspect a chip in Party to read Pip’s recommendation.
- The offer shows a minimum first call. Each effort and skill has its own quote. The last choice spends immediately. Incompatible models and choices you can’t afford are disabled. A missed turn still spends its tokens.
- Plan credit is shared by all active models from a provider. A new encounter refills each subscribed provider separately. A one-time upgrade credits the old plan at full value. There is no calendar or recurring bill.

| Plan | Required seals | Tokens per provider per encounter | Total price |
| --- | ---: | ---: | ---: |
| API | 0 | 0 | $0 |
| Solo | 1 | 2,200 | $62 |
| Studio | 4 | 5,400 | $270 |
| Collective | 8 | 9,900 | $745 |

![Low, medium and high effort options for a partially covered video task](screenshots/overage.png)

In this staged example, Google's Solo plan has **240 tokens left**. Gemini 3.1 Pro on low effort needs 720 tokens, so 480 are billable. At the game's rate of $6.78 per 1,000, that fee rounds up to **$3.26**. Medium costs $5.16. High costs $9.56. Each skill changes the quote again. Look for the orange overage price before making the last choice.

Winning pays the contract price. A bonus adds 22% for a clean run, a deadline sprint or using three different models, as shown during the job. Replaying a completed job pays 52% of the original fee. Missing the deadline, losing a race or withdrawing forfeits the payment and keeps the charges.

If no compatible next call is affordable, the encounter ends in insolvency. A loss with no cash also triggers it. Dismissing the receipt restores the most recent checkpoint, including your balance, purchases, models, specializations, council choices, collectibles and active delivery. An offer you cannot afford in town stays closed. You can still earn money.

Each postcard pays $2 plus $1 per district beyond the first. Courier runs from home or cafés pay $7 plus $2 per district beyond the first. No API calls are needed. **R** follows the delivery address while you carry one.

Only Kit’s home and the mint internet cafés write campaign saves. You can reload through Pause. Settings are saved separately. An interrupted write keeps the previous file as a backup. See [checkpoint.gd](../game/core/checkpoint.gd) for the file layout.

## Making progress

Every brief displays a scope from 1 to 10 and a completion percentage. The underlying work target stays hidden. A failed call leaves the same brief in place. A successful call can add partial progress or finish one task. Excess work does not spill over onto the next brief.

Media direction matters. The six active slots must cover the entire job before the first turn. A model that reads video may produce only text. Editing a clip requires video input and output on the **same** model. One encounter can require many different models, and you can change models every turn. Switching to a different provider adds 12% work to that call.

Effort availability comes from the bundled model snapshot. Standard is the fallback when the listing has no selectable levels. These multipliers are the game’s own balance values.

| Effort | Tokens | Base work | Consistency adjustment |
| --- | ---: | ---: | ---: |
| Off | 0.46× | 0.36× | −1.00 |
| Minimal | 0.55× | 0.49× | −0.70 |
| Low | 0.72× | 0.76× | −0.30 |
| Standard | 1.00× | 1.00× | 0 |
| Medium | 1.00× | 1.09× | 0 |
| High | 1.65× | 1.49× | +0.65 |
| Extra high | 2.30× | 1.88× | +0.90 |
| Max | 3.05× | 2.25× | +1.10 |

Purchasing a skill gives unlimited uses. Pick up to one each turn. A model’s tool calling stat scales the benefit. The skill screen shows the cost, change in work and miss risk for the current selection.

| Skill | Cost | Tokens | Base effect |
| --- | ---: | ---: | --- |
| Spec Driven Development | $32 | 1.16× | 1.34× consistency |
| Documentation | $55 | 1.17× | 1.38× coding |
| Web Search | $64 | 1.18× | 1.42× knowledge |
| Design System | $76 | 1.18× | 1.40× design |
| Subagent Orchestration | $120 | 1.54× | 1.74× speed and 58–80% consistency retained |

The model ratings are tenths between 0.1 and 10.0. A zero media rating marks an unsupported medium. Each task weights a primary and supporting ability. Throughput, effort, skills, practice, perks and provider changes affect work. Scope, district, difficulty and temperament affect the work required. Consistency and temperament affect both miss risk and random progress variation. After two consecutive misses, the next legal call is guaranteed to advance. See [the quote and resolution code](../game/core/battle.gd) for the arithmetic.

Rivals choose independently against the same ordered tasks. Each has a budget, an active roster, learned skills and either a speed or a cost preference. Watch their progress, latest model and accumulated tokens. If the rival runs out of funds, you still have to meet the deadline. A simultaneous finish goes to the lower token total. Kit wins a perfect tie.

## Long-term choices

First completions give two reputation for ordinary contracts, three for side jobs and five for council trials. New ranks grant points for **Steady hands** (−1 percentage point of miss risk per rank), **Token cache** (−3% tokens per rank) and **Overclock** (+4% throughput per rank). Each caps at five. Every ten calls with a model in successful encounters grant a mastery rank, up to five. Each rank adds 2.5% work and 0.18 consistency.

Each council decision has a permanent consequence. A community vote discounts all future model licenses by 2.5 percentage points. The other option pays an immediate grant, starting at $16 and growing by $7 per chapter. The balance of the twelve votes decides which of three charters the city adopts.

## Pacing and evidence

The default campaign tests start at home with the two starter models. They buy only from earned funds, use legal calls and follow the actual paths. The test strategy can read expected work to choose a move and can see the solution when rotating a junction. It cannot predict random rolls. It skips waiting for most animations and clicks through text. Results are examples for specific seeds and shopping choices.

| Route | Jobs | Turns | Losses | Save restores | Parcels | Battle selections |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Community, no postcards | 96 | 1,399 | 12 | 1 | 46 | 4,142 |
| Grants, all postcards | 96 | 1,308 | 9 | 1 | 16 | 3,845 |
| Mixed votes, all side jobs and postcards | 120 | 1,457 | 8 | 3 | 2 | 4,330 |

On the two main routes, normal-speed call effects account for about 40–43 minutes, running between destinations for 15–17 minutes and conversation for about 8,600–8,700 words. At 200–250 words per minute and 1.2–2.3 seconds per selection, these total roughly 2.8–4.4 hours. Allowing another 15–35 minutes for 12 puzzles, offers, shops, saving and travel suggests **about 3–5 hours**. These projections have yet to be checked against a timed human playthrough. Fast effects and skipped dialogue can shorten it.

A separate 100-seed balance probe for all 120 jobs recorded 2,383 losses across 12,000 attempts without skills and 905 across 12,000 with skills. These probes use sample parties and a large cash balance to isolate deadlines and rivals. They do not predict a new player’s bankruptcy rate. The full routes above use the normal economy.
