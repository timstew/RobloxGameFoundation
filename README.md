# RobloxGameFoundation

[![Validate](https://github.com/timstew/RobloxGameFoundation/actions/workflows/validate.yml/badge.svg)](https://github.com/timstew/RobloxGameFoundation/actions/workflows/validate.yml)

A small multiplayer Roblox starter with a playable cooperative round, a server-owned rules engine and a separate two-client Studio test.

**Pulse Relay** gives the team 15 seconds to fill a shared meter. Press **Charge** together to win. The target is 12 pulses per player present at round start. Late arrivals can help immediately. After a win or timeout, the next round begins in four seconds.

## Play locally

Install Git, Python 3.9 or later, [Rokit](https://github.com/rojo-rbx/rokit) and Roblox Studio. Review the pinned tools in [rokit.toml](rokit.toml) before installing.

```sh
git clone https://github.com/timstew/RobloxGameFoundation.git
cd RobloxGameFoundation
rokit install
./dev validate
```

On Windows, use `py -3 scripts/dev.py validate` in place of `./dev validate`. The first run needs internet access for the toolchain, Selene's Roblox library, type definitions and the Luau test runner. The script checks the downloaded definitions and Luau archive against pinned SHA-256 digests.

Open **build/RobloxGameFoundation.rbxlx** in Studio and press Play. This example deliberately disables character spawning and fills the screen with a shared objective. Edit the source files and rebuild to keep changes. Studio saves to the generated place will be overwritten.

## What to inspect

| File | Responsibility |
| --- | --- |
| [Config](src/shared/Config.luau) | Timing, target and request limits |
| [Net](src/shared/Net.luau) | Action name and request validation |
| [Round](src/server/Round.luau) | Pure round transitions and cooldowns |
| [RateLimit](src/server/RateLimit.luau) | Per-connection token bucket |
| [Server](src/server/init.server.luau) | Membership, deadlines, scoring and replicated state |
| [Client](src/client/init.client.luau) | Responsive UI, button activation and server feedback |

The client sends an action and the round it saw. The server supplies the player identity, clock and score change. Replicated attributes let a joining client read the current round. Invalid and excess requests are dropped. Valid requests receive an outcome.

## Development commands

| Command | Result |
| --- | --- |
| `./dev validate` | Check strict headers, formatting, lint and types, run rule tests, build both places and audit the starter |
| `./dev test` | Run [deterministic rule tests](tests/run.luau) without Studio |
| `./dev build` | Rebuild the starter and compare every script source against `src/` |
| `./dev audit` | Check the existing starter without rebuilding it |
| `./dev multiplayer-build` | Build the isolated Studio test place |
| `./dev serve` | Start Rojo for a local Studio connection |
| `./dev format` | Format source and tests with StyLua |

[Run the two-client check](docs/TESTING.md) to verify real replication. GitHub Actions runs the headless checks. It never publishes a place.

## Starting a game

Keep your game's Git remote, publishing destination and credentials separate. Record the exact foundation revision you choose. Start by changing one rule and its tests, then verify a complete round with two clients. For an avatar game, restore character spawning and replace the full-screen board with your own HUD.

The starter has no external game assets, player storage, economy, matchmaking service or cloud credentials. Define those systems for the specific experience before release.
