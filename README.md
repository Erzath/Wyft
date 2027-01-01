# Wyft

[![Lua 5.1 checks](https://github.com/Erzath/Wyft/actions/workflows/check.yml/badge.svg)](https://github.com/Erzath/Wyft/actions/workflows/check.yml)
[License: GPL-3.0-only](LICENSE) · [Security policy](SECURITY.md) ·
[Report a vulnerability privately](https://github.com/Erzath/Wyft/security/advisories/new)

Wyft is a free player services board for **WoW Forever**. Browse by service,
location, price and queue length. Providers set their own prices, including
free services, and manage a first-come, first-served queue.

| Class | Services | Price covers |
| --- | --- | --- |
| Warlock | Summon | One summon to the advertised location |
| Mage | Portal | One portal from the meeting point to the listed city |
| Mage | Food, water, or both | The listed quantity, per item type for combo packs |
| Rogue | Lockpicking | One lock; filter by minimum skill |
| Any | Crafting | One craft; buyer supplies materials |

**Crafting:** Open your profession once, then use **Browse → Crafting → List
professions** to select and post it. Buyers can filter by profession and click
a character to open their WoW trade link, then **Whisper** to arrange a craft.
With the whisper open, Shift-click the item in WoW's profession window to link it.
If the native link fails, Wyft can open a separate viewer of the crafter's
last shared learned recipes. Both players should update, and crafters should
open each profession once to refresh their list. **Link to Crafter** prepares
a whisper for you to review and send.
[How crafting works](Wyft/README.md#crafting).

**[Work Orders](Wyft/README.md#work-orders):** Use `/wyft orders` to search
2,234 Forever recipes, check materials against your bags and post a request.
Crafters can claim an order and arrange the trade by whisper. Both players
confirm completion. No additional addon is required.

List multiple services at once with separate prices and a shared queue.
For example, a Rogue can offer both Lockpicking and Engineering.

**Testing:** the simulated clients pass local tests. In-game discovery, invitations
and behavior on busy realms still need player testing.

[Download the stable release](https://github.com/Erzath/Wyft/releases/latest) ·
[CurseForge](https://www.curseforge.com/wow/addons/wyft-summons-portals-more) ·
[First live test](Wyft/README.md#first-live-test) ·
[Join Discord](https://erzath.github.io/Wyft/discord/) ·
[Report a bug](https://github.com/Erzath/Wyft/issues/new)

## Get started

1. Extract the **Wyft** folder from the release asset into `Interface\AddOns`.
2. Enable Wyft at character selection. Left-click the minimap **W** or type
   `/wyft` to browse. Right-click to offer services. Drag to reposition the
   button, or use `/wyft minimap reset` to restore it.
3. Use `/wyft offer` to choose a service, meeting point and price. Customers choose
   a category in **Browse**, check the listing and click **Book**.

Browse six player cards or click **List view** to scroll ten cached rows at a time.
Filter by meeting location or minimum profession skill. Right-click a listing
to bookmark, rate or avoid the provider privately on this character.
Hover over a listing for full service and profession details.
Open **Options** or type `/wyft config` to choose Town board, Classic,
Modern or Match UI. Match UI can pick up your active NaowhForever palette
and fonts. Search and preview fonts registered by other addons through
LibSharedMedia. Your appearance settings are saved per character. Open
`Wyft/Artwork/backdrop.html` to prepare a custom background in your browser.

Wyft uses its own network. For your first test, bring a friend on the same
realm, ruleset and faction. Both players need compatible builds: 0.18.0-alpha
and later use a separate network from 0.17.0. See the [player guide](Wyft/README.md).

## Review the rules

| Where to look | What to check |
| --- | --- |
| [Market.lua](Wyft/Market.lua) | Price first, then queue length, or the reverse if the customer prefers. Exact ties are shuffled locally. |
| [Crafting.lua](Wyft/Crafting.lua) | Native profession links, published professions and skill ranks. |
| [Network.lua](Wyft/Network.lua) | Listing expiry, request IDs, sender checks, and queue order. |
| [Window.lua](Wyft/Window.lua) | What a customer sees and how a provider is selected. |
| [Listings.lua](Wyft/Listings.lua) | Card and list layouts, portraits and displayed skills. |
| [Simulated clients](tests/wyft.lua) | Tie permutations, stale fares, cancellations, timeouts and booking flow. |

Names identify who to contact. They don't determine ranking. Neither payment
to the project nor developer status grants a better position.

## Contribute

Run `lua5.1 tests/wyft.lua` from the repository root. Each push and pull
request runs the same simulation. For changes affecting discovery or ordering,
include a test demonstrating the effect on competing listings.

When reporting an in-game issue, include your client build, Wyft version,
the steps taken by each player, and any Lua error. Please redact player names.

## License

Copyright © 2026 Wyft contributors. Wyft is free software licensed under the
[GNU General Public License, version 3 only](LICENSE) (`GPL-3.0-only`).
You may use, modify and redistribute Wyft under those terms. Wyft is
provided without warranty.
