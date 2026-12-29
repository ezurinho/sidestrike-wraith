# Autonomous agent

The **Agent** is an optional toggle (off by default) that turns the bot into
a small self-managed brain with no LLM and no internet. It runs inside the
same script loop. It does four things in a loop:

1. **Observe** the game and the bot.
2. **Decide** one action for the current situation.
3. **Act** on the bot settings or the queue.
4. **Learn** from the result of the next match.

The Home tab adds an **Agent** card that shows the last action and why:
`Agent: ON  ·  last: profile Defense  ·  why: form 1W 3L  ·  W  ·  decisions 12  ·  wins 8 (67%)`.

## Observe

`Stats.agentTick` reads the live state every 2 seconds:

| Signal | Source |
| --- | --- |
| Ping and jitter | `state.lastPing`, `state.lastJitter` |
| Loss streak | `state.lossRun` |
| Win streak | `Stats.data.total.streak` |
| Form | last 4 matches (`Stats.recentMatches`) and total win rate |
| Weak shot | `Stats.data.shots` (lowest hit rate with 4+ tries, under 50%) |

`Stats.agentObserve` turns the signals into one situation (context) and a
short reason:

| Context | When | Reason text |
| --- | --- | --- |
| `ping` | ping 250 ms+ or jitter 100 ms+ | `ping 300 ms` / `jitter 120 ms` |
| `tilt` | 3 losses in a row | `3 losses in a row` |
| `weak` | one shot under 50% with 4+ tries | `FLIP SHOT 1/6` |
| `slump` | 3 losses in the last 4, or win rate under 40% (10+ matches) | `form 1W 3L` / `win rate 35%` |
| `hot` | win streak 2+ | `win streak 3` |
| `steady` | nothing above | `all normal` |

## Decide and act

Each context has a short list of actions. The first one is the default when
the agent has no memory yet:

| Context | Actions |
| --- | --- |
| `ping` | `hold` (pause queue 2:00), `keep` |
| `tilt` | `tilt_on` (Tilt Guard on, pause queue 10:00), `safe` (profile Safe), `keep` |
| `weak` | `train_shot` (Shot Trainer on with the weak shot), `keep` |
| `slump` | `safe`, `defense` (profile Defense), `keep` |
| `hot` | `aggro` (profile Aggro), `auto_on` (Auto Queue on), `keep` |
| `steady` | `keep` |

While the agent holds the queue, Queue status adds `  ·  AGENT HOLD 1:30`
and the queue stays paused until the ping is good again. When the agent
changes a setting it also syncs the panel toggles and sliders.

The agent decides when the context changes or after 45 seconds. It does
not decide again while Tilt Guard is already pausing the queue.

## Learn

Every decision is saved as `pending` in `Stats.data.agent`. When the next
match ends, `Stats.agentCredit` adds the result to that action's memory:

- win = 1, draw = 0.5, loss = 0
- `pol[context][action]` stores `n` (decisions) and `s` (sum of rewards)
- value = `(s + 0.5) / (n + 1)` (Laplace smoothing, starts at 0.5)

This is the same idea as the online bandit in `docs/learning.md`. The
agent exploits the action with the best value and explores a random action
25% of the time (`roll < 0.25`), so it keeps trying alternatives and
updates its memory. Over time it picks the action that won more matches
in each situation instead of a fixed rule.

Memory lives in the stats file (`Stats.data.agent`) and survives reloads.
**Reset Agent** (Stats tab) clears the memory and the pending decision.

## Settings and tests

- Toggle: **Toggles → Agent** (default off, saved to disk).
- Card: **Home → Agent** (`UI.setAgent`).
- Button: **Stats → Reset Agent**.
- Copy Stats adds the agent line; Copy Diag adds `agent ...`.
- Pure functions tested in `tools/func_test.py`: `agentVal`, `agentActs`,
  `agentPick`, `agentObserve`, `agentActText`, `agentWeakShot`,
  `agentCredit`, `agentLine`, `queueAgent`, plus end-to-end `agentTick`
  checks for hold, release, tilt pause and weak shot training.
