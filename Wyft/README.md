# Wyft 0.21.3

Copyright © 2026 Wyft contributors. Licensed under the GNU General Public
License version 3 only (GPL-3.0-only), without warranty. See `LICENSE` in
the release or [read the license online](https://github.com/Erzath/Wyft/blob/main/LICENSE).
[Security policy and private reports](https://github.com/Erzath/Wyft/security/policy).

An independent, free services board for WoW Forever. Wyft uses its own
network. Both players need the WYFT2 protocol for the scoped marketplace.
Older versions use a separate network and cannot exchange listings or orders
with this version.

## Install

**Upgrading from 0.20 or earlier?** Wyft now includes Summons and Portals.
Install only the optional modules you want, alongside Wyft:

| Folder | Adds |
| --- | --- |
| `Wyft_TradeServices` | Food & Water and Lockpicking |
| `Wyft_Crafting` | Crafting, profession viewer, recipes and Work Orders |

Each module requires Wyft 0.21.0 or newer, not the other module. Enable it
on both players' clients. The sidebar adjusts at login. Keep the `WTF` folder:
existing prices, ratings, order drafts, professions and history stay in WyftDB.
Back up custom artwork before replacing the old Wyft addon folder.

Install [Wyft on CurseForge](https://www.curseforge.com/wow/addons/wyft-summons-portals-more)
or use the ZIP attached to a stable GitHub release.

Exit the client and extract the zip into the game's `Interface\AddOns` folder.
Check that `Interface\AddOns\Wyft\Wyft.toc` exists (no nested `Wyft` folder).
Enable Wyft on the character screen. Left-click the teal **W** near the
lower left of your minimap to browse or close Wyft. Right-click to offer a
service. Drag the icon around the rim to move it. Placement is per character.

## Customize your board

Open **Options** or type `/wyft config` (`/wyft options` also works).
Changes apply immediately and are saved per character.

**Listing appearance:** Choose a six-digit text color such as `#FFE6A3`, or
leave it blank for automatic contrast. To use artwork, open the
[backdrop maker](Artwork/backdrop.html) in a browser, choose a crop and save
`Background.tga` next to it in `Interface\AddOns\Wyft\Artwork\`. Keep a backup
before updating. `Interface\WyftMedia\Background.tga` remains a fallback.
Restart the game, choose **Listing appearance**
→ **Use image**, adjust the shade, then **Preview** and **Save appearance**.
The file is local to this game installation. **Reset appearance** restores
the theme's listing colors and background without changing other preferences.
No media addon is required.

- **Town board** uses parchment and a wooden frame. **Classic** uses the game's
  dark dialog frame and gold text.
- **Modern** is the new default. It uses dark blue panels with teal accents and PT Sans when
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
  for ten rows at a time, or **Card view** to return. Scroll with the mouse
  wheel or use the arrows to jump ten rows. Scrolling reuses the visible rows
  and cached results without network requests or re-sorting. Wyft remembers
  the view per character. Changing views preserves the order of the listings.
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
**Summons** shows Warlocks. **Portals** shows Mage portals. **Food & Water**
includes food, water and combination bundles. Click **Any service** to narrow
those offers. **Lockpicking** lets you set a minimum skill, and **Crafting**
lets you select a profession. Use **All** to browse across categories.
You can also set a maximum price and search by service, destination or meeting point.

Your Wyft version is in the board footer. Hover over a listing to see
the provider's version. Older clients do not report one, and a new arrival
may wait up to a minute for that update. Version labels never affect booking.

You can book a **summon** while advertising your own services if your customer
queue is empty and you have no current booking. Your listings stay active while
you wait. Changing zones closes fixed-location listings. To book other services, close your
listings on Offer (`/wyft stop` closes all). If **Book** is grey, hover over
the disabled button for the reason.

Use `/wyft offer` and click the service you want to provide, even if your
class has only one choice. Browse filters never select your offer. The meeting
point defaults to your current zone. Click **Location...** and pick a continent,
zone and dungeon, raid or landmark. **Current zone** skips the first two steps.
Choose **Anywhere** if you can travel. The listing stays up across zone changes
and matches any meeting zone or landmark, including **My zone**. Portal destinations
are still filtered separately. Whisper to agree where to meet.
Choose **Zone only** for no landmark or **Other** to type one. On Browse, click
**Any location** or the **Location** header. **My zone** follows zone changes;
choose a continent and zone for a fixed destination. **Clear location** removes
the filter. This matches advertised meeting points, not actual distance.
For crafting, select a profession and enter **Min. skill** (e.g. Blacksmithing,
250). A positive minimum excludes unreported ranks and doesn't verify recipes.
Check the preview, then click
the named post button (for example, **Post Lockpicking**). The price is the
total for one booking:

- **Warlock:** one summon to your location.
- **Mage portal:** click **Choose city**. Alliance destinations are Stormwind,
  Ironforge and Darnassus; Horde destinations are Orgrimmar, Undercity and
  Thunder Bluff. Unlearned spells are disabled when spellbook data is available.
  Customers use **Portals → All cities** to choose a destination. The meeting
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
quoted price.

**Multiple listings:** Post one service, then select another on **Offer**.
For example, a Rogue can post Lockpicking and Crafting at different prices
and meeting points. A green line marks each active service. All bookings
share one queue in arrival order. Select a service and click **Close listing**
to withdraw just that listing. Existing bookings keep their original price.

## Work Orders

Open **Browse → Work Orders** or `/wyft orders`. Search the bundled Forever
catalog by item, spell ID or reagent. Pick a profession, type, slot and
material to narrow results. Missing icons use the game's item or enchant icon,
then a representative slot or category image. **Find crafters** sets the profession and minimum
skill in Crafting. Click **View** to check their last shared recipes.
Data: LibForeverProfessions and AllTheThings, build 1.60.1.71619. See
`Wyft_Crafting/WorkOrders/Credits.txt` for sources and attribution. No library install needed.

**Select** a recipe to see its required materials. Enter the number of crafts
(not output items); the preview accounts for batch sizes. **Check bags** reads
current inventory, excluding the bank. A question mark means unavailable.
Set a total tip, material preference, meeting point and optional note. **Save
draft** stores one draft per character, replacing the last. **Resume draft**
restores it. Saving a draft never broadcasts it.

**Post work order** publishes the recipe, quantity, tip, material choice,
meeting point and notes to other Wyft users on your faction. Keep private
information out of notes. You can have one active order and one claim.
**Available** shows nearby channel users' orders as they arrive (allow 25
seconds). Click **Details** then **Claim order** only if you know the recipe.
Use **Options → Orders: auto invite** to switch to manual invitations.
The customer's addon confirms the first claim it accepts. The confirmed
crafter's client requests a party invite for the customer unless already grouped
together. If blocked, use `/invite Name`. Wait for confirmation
under **Claimed**, whisper to arrange the trade and both click **Confirm
completion** afterward. Trading, payment and crafting are manual.

Open orders expire after the chosen time. **My Orders** lets you cancel,
or reopen a paused order after release or a lost connection. Confirm with
the crafter first. Claims time out after 75 seconds without contact. Orders
are online only; a reload or logout ends your live state, not the saved draft.

On **Available**, click **All skills** to cycle through your professions,
recipes within your rank, and verified learned recipes. Open your own
profession and revisit Available to refresh. Where the client cannot verify
knowledge, check manually before claiming; unverified recipes are excluded
from **Known recipes**. Rank alone does not establish knowledge.

Claim and completion alerts use your customer sound setting. **Order log**
keeps the last 50 outcomes on this character, excluding notes and locations.
Listed tips are not proof of payment.

## Crafting

**List a profession:** Go to **Browse → Crafting → List professions** or
`/wyft craft`. Open your own profession in WoW and leave it open until Wyft
confirms the saved recipe count. Repeat for each profession. Select the saved professions
that you want to offer, choose a meeting point and fee, and click **Post
Crafting**. Newly saved professions start unchecked. Use **Manage listing** to
see your own active listing; Browse shows other characters.

**Find a crafter:** In **Browse → Crafting**, click **All professions** and
choose a profession. Click a character or **View** to open their profession.
With multiple professions and no filter, choose one when prompted.
Wyft directly requests the crafter's
last saved learned recipes for that listing. Both players should update to
0.19.0 or newer. Crafters: open each profession after updating and after
learning recipes, and let it finish loading to refresh your saved list.

The separate movable viewer shows only matching recipes in Wyft's catalog.
It opens to the board's right when space permits. Drag it to reposition it.
Search, cycle categories, scroll with the mouse wheel, and select a recipe
to see materials for one craft and your bag counts. Shift-click a recipe
to link the item or enchant in chat, or use **Link to Crafter** to prepare
a whisper. Review it and press Enter to send.
Use the whisper to agree on the item, materials and
fee. The crafter can add you to the queue with `/wyft add Name`.

If your profession still says **Open first**, leave your profession open and
type `/wyft link` to retry. A chat link alone cannot supply your recipes.

## First live test

1. On two same-faction characters on the same realm and ruleset, open `/wyft`. Look for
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
- `/wyft offer` or `/wyft drive` opens the provider queue. `/wyft stop` withdraws
  all listings without dropping current customers. Changing zones withdraws fixed locations only.
- `/wyft add Name` adds someone manually for the service selected on **Offer**.
  They don't need Wyft. Manual entries stay until you remove them
  or reload. Use `/invite Name` if the client blocks the invite button.
- `/wyft cancel` cancels your request.
- `/wyft history` shows up to 100 recent completions, plus lifetime provider
  totals. These are quoted prices, not measured gold income. This data and
  the last prices are stored per character in `WyftDB`.

## Player records and travel reviews

Right-click a queue entry or use **Review** in History. Private stars,
notes, payment flags and Avoid stay on this character. **Done** never posts
a review. Only eligible completed Wyft summons and portals enable **Publish**.
Select a separate public score and optional outcome, then publish or withdraw.
Customer and provider scores are separate. A newer vote replaces your previous
vote for that character and role. The review names both characters.
Use `/wyft buyer Name` or `/wyft seller Name` to revisit a player, remove
Avoid or withdraw a published review even after a booking leaves History.

Feedback comes from players, not verified payments. Each client sees its own
30-day sample, not a global database. **Check online** asks online reviewers
for their latest votes. Withdrawals reach connected clients and can be picked
up on a later check; offline copies can persist until expiry. No forwarding,
automatic blocks, queue changes or ranking penalties. The addon cannot prove
that a modified client actually completed a booking.

## Private provider preferences

Right-click a card or row to bookmark a player, give them a personal rating
from 1 to 5, or avoid them. These preferences are saved on this character
only. Click **All providers** to cycle through bookmarks, ratings of 4 or 5,
avoided players, and back to all. These filters show active offers only.
Avoid hides the player's offers and declines new requests without cancelling
existing bookings. To undo it, right-click their offer in **Avoided** and
click **Remove avoid**, or use `/wyft unavoid Name` even if they're offline.
Preferences are never broadcast or used to rank offers.

## What determines order?

`Market.lua` filters expired and full listings, then applies your search and
price cap. Lowest price first breaks ties by queue length. Shortest queue
first breaks ties by price. Each new result set shuffles exact ties locally.
No name, donor status, creator flag, previous earnings or advertising frequency
is a ranking input. The customer chooses the provider. Queue order is arrival
order at the provider; only the first entry has an enabled Invite or Ready button.

## Known limits

This build targets interfaces 16001 and 16002. Real-client channel delivery,
party permissions and behavior at scale still need live testing. Listings
are self-reported, one per service per character. No server verifies skill, spells,
inventory, price, destination or payment. The meeting point is selected by the
provider. The board is not a global registry: clients must be able to
communicate on the same channel. There is no cross-layer guarantee.

Wyft separates temporary channels by faction and ruleset. Every message,
including addon whispers, uses a `WYFT2` prefix scoped to faction, RP, PvP,
Hardcore and the realm ID exposed by the game. When Forever hides realms
(ID zero), server routing still applies. RP-PvP is distinct from RP, PvP and
Normal. Unknown rules or faction keep the marketplace offline while Wyft
retries. The local recipe browser still works. This filters compatible clients;
the addon cannot authenticate a modified client's self-reported flags.

Listings refresh every 20 seconds. Booking requests and status updates use addon whispers with
listing and request IDs. Pending requests time out after 15 seconds;
confirmed bookings exchange heartbeats every 20 seconds. Active listings
and queues are session-only. If a message is lost, confirm with the other
player before booking again.
