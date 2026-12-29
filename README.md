# Wyft

[![Lua 5.1 checks](https://github.com/Erzath/Wyft/actions/workflows/check.yml/badge.svg)](https://github.com/Erzath/Wyft/actions/workflows/check.yml)

Wyft is a free Warlock summon board for **WoW Forever**. Riders compare
destinations, fares and queue lengths. Warlocks set their own fares, including
free summons, and manage a first-come, first-served queue.

**Alpha:** the simulated clients pass local tests. In-game discovery, invitations
and behavior on busy realms still need player testing.

[Download the alpha](https://github.com/Erzath/Wyft/releases) ·
[First live test](Wyft/README.md#first-live-test) ·
[Report a bug](https://github.com/Erzath/Wyft/issues/new)

## Get started

1. Extract the **Wyft** folder from the release asset into `Interface\AddOns`.
2. Enable Wyft at character selection. Open `/wyft` on both characters.
3. As a Warlock, use `/wyft drive` to post a fare and landmark. As a rider,
   search for the destination and click **Book**.

Wyft uses its own network. For your first test, bring a friend on the same
realm and faction. See the [player guide](Wyft/README.md) for all commands.

## Review the rules

| Where to look | What to check |
| --- | --- |
| [Market.lua](Wyft/Market.lua) | Fare first, then queue length, or the reverse if the rider prefers. Exact ties are shuffled locally. |
| [Network.lua](Wyft/Network.lua) | Listing expiry, request IDs, sender checks, and queue order. |
| [Window.lua](Wyft/Window.lua) | What a rider sees and how a driver is selected. |
| [Simulated clients](tests/wyft.lua) | Tie permutations, stale fares, cancellations, timeouts and booking flow. |

Names identify who to contact. They don't determine ranking. Neither payment
to the project nor developer status grants a better position.

## Contribute

Run `lua5.1 tests/wyft.lua` from the repository root. Each push and pull
request runs the same simulation. For changes affecting discovery or ordering,
include a test demonstrating the effect on competing listings.

When reporting an in-game issue, include your client build, Wyft version,
the steps taken by each player, and any Lua error. Please redact player names.
