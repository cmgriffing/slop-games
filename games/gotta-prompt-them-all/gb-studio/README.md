# Gotta Prompt Them All

A six-district Game Boy Color RPG about turning a CS degree, $24, and one API key into a small studio. Play the .gbc file on a compatible emulator or flash cartridge. The game runs offline and never charges real money.

## First five minutes

Press Start or A. Walk right to Luz beside the taco shop, face her and press A. Read her brief, take the job and pick GPT-5 Nano. Medium effort spends $9 out of $24 and may need a follow-up. If the job stalls, try a cheaper call to finish. A failed call still costs money.

Use the D-pad to move or cycle choices. A accepts and B goes back. At the model list B abandons the job, with money already spent gone. Start opens the field kit while walking. In the browser use arrows, Z, X and Enter.

Walk up to the door of HOME in the Mission or a striped red internet café in SoMa or Japantown. Choose Save to replace the single battery-backed slot. Continue loads it from the title screen. Starting a new game leaves the existing slot intact until the next save. Bankruptcy reloads the last save or restarts graduation day if there is none.

## Route

| District | Contacts | Bring |
|---|---|---|
| Mission | Luz and Nico | Code and design |
| Golden Park | Ivy and Omar | Image input and generation |
| SoMa | Jin and Rae | Coding and knowledge |
| Japantown | Sol and Bea | Audio input and output |
| Pier 39 | Kit and Uma | Video input and output |
| South Beach | Dex and Ada | Speed, savings and a strong coding model |

Follow the arrows at the screen edges. The north row runs Park, Japantown, Pier. The south row runs Mission, SoMa, South Beach. Return to old clients for 75% payouts. Two wins clear each district. In the final hackathon, finish each sprint before your rival. Ties favor you. Rivals have finite budgets and stop advancing when they cannot pay for another call. Losing a sprint costs $15 in addition to your API spend.

## Field kit

- **Models + Party** lets you buy, bench or equip models. Browse left and right. You can carry four at once. A purchase fills a free slot automatically. An X identifies a model that cannot handle the current input or output. All tasks must be covered before an encounter can start.
- **Skill Shop** sells permanent, reusable skills. Spec Driven improves consistency. Subagents increase speed at a reliability cost. Search, Design System and Documentation boost knowledge, design and coding respectively. Higher tool skill improves the trade. Choose one skill per call or skip it.
- **Provider Plans** uses left and right for providers and up and down for tiers. A one-time payment gives 400 or 1,000 tokens per encounter to all models from one provider. Each upgrade costs its listed price. The allowance persists across tasks in that encounter. Only excess tokens incur API fees. Red OVER API quotes show the exact overage before you commit. BUST means the call is unaffordable and will trigger rollback.
- **Map + Help** shows the route and controls. Press left or right to change pages.

## Editing and building

Open project.gbsproj with GB Studio 4.3.2. Use Run or Export ROM. Keep the plugins directory with the project. No engine ejection or internet connection is required. The game targets color-only hardware and uses MBC5 with battery-backed RAM. Emulator save files can depend on the exact build.

The editor owns the title, six Top Down districts, character interactions, collision layers, edge transitions, saves and the terminal scene. Actor scripts store the client number and push the current scene. The terminal invokes the local contract plugin via GBVM. The scene stack restores the player's position and facing on return. A bankruptcy flag branches to the standard GB Studio load event. Persistent state lives in named GB Studio variables. Turn state is temporary.

| File under plugins/contract/engine | Edit here |
|---|---|
| include/roster.h | Providers, models, prices, ratings, capability masks and skills |
| include/briefs.h | Opponents, payouts, task lists, scopes, temperaments and difficulty vectors |
| src/battle.c | Effort choices, eligibility, progress, billing, RNG and rival behavior |
| src/shop.c | Collection, subscriptions, guide and party management |
| src/contract.c and include/desk.h | Native entry point, screen rendering, controls and sound effects |
| include/desk_art.h | 2-bit portraits, lettering and brand tiles |

Ratings and difficulties use tenths. The six axes in the tables are code, knowledge, design, image, audio and video. A task's hidden target is twice its scope times the sum of its axis weights. Each roll combines weighted ability, throughput and effort, then applies consistency and temperament. Effort changes both output and billable tokens, with diminishing returns. Rates are dollars per 100 tokens. The encounter tracks 10-token units and rounds charges up to whole game dollars.

## Sources and credits

All game backgrounds, character art, bitmap lettering, frame and cursor were drawn for this project. The three provider marks were rasterized from [Simple Icons 13.21.0](https://github.com/simple-icons/simple-icons/tree/13.21.0/icons). Original SVGs are under reference. Marks belong to their owners. No affiliation is implied.

[OpenRouter's models endpoint](https://openrouter.ai/api/v1/models) supplied the eight model records in reference/models.json. Storefront names are abbreviated. Prices, ratings, throughput, effort effects and plans are game mechanics. Effort choices are simplified per model. See [OpenAI reasoning controls](https://developers.openai.com/api/docs/guides/latest-model?model=gpt-5) and [Gemini thinking controls](https://ai.google.dev/gemini-api/docs/thinking).

The upstream GB Studio format notice is in LICENSE. The local plugin adds gameplay code to the standard runtime. No bundled sample scene, sprite, tileset, typeface, UI graphic or music track is used.
