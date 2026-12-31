# Wyft 0.7.0 alpha

Copyright © 2026 Wyft contributors. Licensed under the GNU General Public
License version 3 only (GPL-3.0-only), without warranty. See `LICENSE` in
the release or [read the license online](https://github.com/Erzath/Wyft/blob/main/LICENSE).
[Security policy and private reports](https://github.com/Erzath/Wyft/security/policy).

An independent, free services board for WoW Forever. Wyft uses its own
network. Version 0.1 clients still see summons. Both players need 0.2 or
later for Mage and Rogue bookings, and 0.5 or later for crafting.

## Install

Exit the client and extract the zip into the game's `Interface\AddOns` folder.
Check that `Interface\AddOns\Wyft\Wyft.toc` exists (no nested `Wyft` folder).
Enable Wyft on the character screen. Left-click the teal **W** near the
lower left of your minimap to browse or close Wyft. Right-click to offer a
service. Drag the icon around the rim to move it. Placement is per character.

## Customize your board

Open **Options** or type `/wyft config` (`/wyft options` also works).
Changes apply immediately and are saved per character.

- **Town board** uses parchment and a wooden frame. **Classic** uses the game's
  dark dialog frame and gold text.
- **Modern** uses flat, dark blue panels with teal accents and PT Sans when
  available. **Match UI** reads the active NaowhForever theme and fonts if
  available. Otherwise it uses a dark layout with the registered Naowh font
  or your game UI font. Reopen Options to refresh after changing profiles.
- Click **Typeface**'s current value to search and preview installed shared
  fonts. Choose **Use automatic font** to follow your theme again. Adjust
  text with **A- / A+** independently of window scale, and toggle outlines.
  Buttons cap text size to leave room for labels.
- **Modern accent** cycles through Auto, Class, Teal, Blue, Amber and Violet
  in Modern and Match UI. Use Auto to follow the active palette.
- No other addon is required. Fonts from LibSharedMedia are loaded from
  enabled addons, not bundled with Wyft. Wyft never changes their settings.
- Drag the lower-right corner to scale the board from 50% up to the largest
  size that fits your screen. Right-click the grip for 100%. Options also
  has 5% steps. Switch **Movable** to **Locked** to prevent dragging.
- Under **New customer sound**, click the sound name to cycle through Map
  ping (default), Whisper, Ready check, Quest log and Muted. **Test** plays
  a preview using the game's sound effects volume. Only new incoming
  bookings trigger the alert, not manual additions or queue updates.
- Browse starts with six cards in a 3×2 grid. Click **List view** above the filters
  for ten rows per page, or **Card view** to return. Wyft remembers the view
  per character. Changing views preserves the order of the listings.
- Cards use still portraits when WoW can identify the player locally. Otherwise
  they use a race portrait, class badge or service icon. Toggle **Portraits
  and icons** in Options. Queue and history spacing is a separate setting.
- Version 0.6+ providers share class, level, character GUID, race, sex and the
  skill ranks of listed professions with the board. Older listings still work
  with fewer details. Hover for full details or filter by profession to see
  that profession's rank. These details do not affect ranking.
- Show, hide or reset the minimap button. **Center window** returns the board
  to the middle of the screen.
- **Restore defaults** resets display and sorting preferences, including both
  positions. It preserves prices, history and current bookings.

## Browse and offer services

Open `/wyft` to browse **All** services. Choose a category in the left sidebar.
**Summons** shows Warlocks. **Travel** shows Mage portals. **Food & Water**
includes food, water and combination bundles. Click **Any service** to narrow
those offers. **Lockpicking** lets you set a minimum skill, and **Crafting**
lets you select a profession. Use **All** to browse across categories.
You can also set a maximum price and search by service, destination or meeting point.

Use `/wyft offer` and click the service you want to provide, even if your
class has only one choice. Browse filters never select your offer. The meeting
point defaults to your current zone. Click **Location...** and pick a continent,
zone and dungeon, raid or landmark. **Current zone** skips the first two steps.
Choose **Zone only** for no landmark or **Other** to type one. On Browse, **Pick**
fills the search box; clear it to see all locations. Check the preview, then click
the named post button (for example, **Post Lockpicking**). The price is the
total for one booking:

- **Warlock:** one summon to your location.
- **Mage portal:** click **Choose city**. Alliance destinations are Stormwind,
  Ironforge and Darnassus; Horde destinations are Orgrimmar, Undercity and
  Thunder Bluff. Unlearned spells are disabled when spellbook data is available.
  Customers use **Travel → All cities** to choose a destination. The meeting
  point is where the Mage casts the portal.
- **Mage food or water:** enter the number of items, not stacks. For
  **Food + water**, entering `20` means 20 food **and** 20 water. Confirm
  the item rank with your customer before trading.
- **Rogue:** enter your current lockpicking skill and charge per lock.
  The customer can put their lockbox in the trade window's non-traded slot.
- **Crafting (any class):** charge a fee per craft, excluding materials.

Use **Invite** for summons and portals. For other services, click **Ready**
to tell the first customer to trade without sending a party invitation.
Perform all casts, trades and payments manually. Click **Done** to log the
quoted price. Close the listing and clear pending bookings before switching
services. Wyft remembers each service's price separately.

## Crafting orders

**List a profession:** Open your own in-game profession window once so Wyft
can save its trade link. Repeat for each profession. Go to **Browse → Crafting
→ List professions** or `/wyft craft`. Select the professions marked **Link**
that you want to offer, choose a meeting point and fee, and click **Post
Crafting**. Newly captured links start unchecked. Use **Manage listing** to
see your own active listing; Browse shows other characters.

**Find a crafter:** In **Browse → Crafting**, click **All professions** and
choose a profession. Click a character or **View** to open the same profession
window as a trade chat link. With multiple professions and no filter, choose
one when prompted. **View** uses only WoW's trade link and prints a clickable
copy in chat. **Recipes** opens Wyft's catalog. If a link is missing, Wyft
0.5.2+ asks the crafter's addon for it directly. Both players should update.

If your listing says **Recipes** instead of **Link**, open the profession and
type `/wyft link`. If automatic capture fails, type `/wyft link ` with a space,
insert your own profession chat link using the game's Link button, then press
Enter. Wyft shares the link immediately if that profession is already listed.

**Optional order catalog:** In `/wyft craft` → **My recipes**, review your
books. **Import open book** does the same thing as `/wyft scan`: it replaces
that profession's saved recipes with learned names, including replacing any
manual entries. Reimport when you learn new recipes. If the game doesn't
provide recipe data, select a profession, type a recipe and click **Add recipe**.
Use **Remove** for individual entries or **Unlist profession** to hide a whole
book. Saved books are per character. Only books marked **+** are included when
you click **Back**, set your meeting point and fee, and click **Post Crafting**.
One fee applies to all your published recipes. Close the listing to make changes.

**Request a recipe:** Click **Recipes** next to the crafter. Select a profession, type part of a
recipe name and click **Search**. Use **Whisper** to confirm materials and
details. **Request** sends the selected recipe to that crafter's queue for
one craft. The crafter clicks **Ready**, then **Done** after the actual trade.
The buyer supplies materials. Wyft does not hold items or gold, verify recipe
ownership, or perform the trade. Requests are direct, not public or offline orders.

Selected professions share their native links when available. Removing a recipe
from Wyft does not hide it in the game's profession window. Catalog searches and results travel
by addon whisper, three names per page. Search terms go to the selected crafter.
Recipe names use the crafter's client language; names over 70 bytes are skipped.

## First live test

1. On two same-faction characters on the same realm, open `/wyft`. Look for
   **Channel joined** on both. This indicates local channel membership, not
   confirmed delivery to other players. Wyft uses one temporary custom channel
   slot starting when you open it. If joining stalls, check for a free slot.
2. On a Warlock, open `/wyft offer` and select **Summon**. Choose a landmark
   and gold price (`1.50` means 1g 50s; `0` is free). Check that you have
   the spell, a Soul Shard and assistants ready, then click
   **Post Summon**. Closing the window keeps you listed.
3. On the rider, wait up to 20 seconds for an advertisement. Search by zone
   or landmark, optionally enter a maximum gold price, and click **Book**.
   Verify both screens show the same fare and queue position. Try cancelling
   once, verify removal on the driver, and book again.
4. As driver, click **Invite** for the first rider. Check the party invite
   actually arrived. Summon and trade normally. Click **Done** to log the
   quoted fare on both clients, or **X** to decline. Check `/wyft history`.
5. Close the listing and confirm it disappears on the rider. A lost withdrawal
   expires after 65 seconds. Try `/reload` on one side during a second test:
   the other side should clear the abandoned booking within 75 seconds.

## Commands

- `/wyft` toggles the window. `/wyft browse` or `/wyft ride` opens the board.
- `/wyft minimap reset` shows the icon at its starting position. Use
  `/wyft minimap hide` or `/wyft minimap show` to change visibility.
- `/wyft offer` or `/wyft drive` opens the provider queue. `/wyft stop` withdraws the listing
  without dropping current riders. Changing zones also withdraws it.
- `/wyft add Name` adds someone who whispered you manually to your non-crafting
  queue. They don't need Wyft. Manual entries stay until you remove them
  or reload. Use `/invite Name` if the client blocks the invite button.
- `/wyft cancel` cancels your request.
- `/wyft history` shows up to 100 recent completions, plus lifetime provider
  totals. These are quoted prices, not measured gold income. This data and
  the last prices are stored per character in `WyftDB`.

## What determines order?

`Market.lua` filters expired and full listings, then applies your search and
price cap. Lowest price first breaks ties by queue length. Shortest queue
first breaks ties by price. Each new result set shuffles exact ties locally.
No name, donor status, creator flag, previous earnings or advertising frequency
is a ranking input. The customer chooses the provider. Queue order is arrival
order at the provider; only the first entry has an enabled Invite or Ready button.

## Alpha limits

This build targets interfaces 16001 and 16002. Real-client channel delivery,
party permissions and behavior at scale still need live testing. Listings
are self-reported, one per sending character. No server verifies skill, spells,
inventory, price, destination or payment. The meeting point is selected by the
provider. The board is not a global registry: clients must be able to
communicate on the same channel. There is no cross-layer guarantee.

Network messages use prefix `WYFT1`. Listings go to `WyftSummons` every
20 seconds. Booking requests and status updates use addon whispers with
listing and request IDs. Pending requests time out after 15 seconds;
confirmed bookings exchange heartbeats every 20 seconds. Active listings
and queues are session-only. If a message is lost, confirm with the other
player before booking again.
