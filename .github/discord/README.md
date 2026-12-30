# Wyft Discord launch kit

In Discord, select **+ → Create My Own → For a club or community**. Use
**Wyft | WoW Forever** and the [512 px Wyft icon](https://raw.githubusercontent.com/Erzath/Wyft/main/.github/curseforge/Wyft.png).

## One-time setup bot

Use a new server. The script creates missing categories, channels, eight roles,
read-only announcements, private staff access, welcome and playtest posts, and a
tagged help forum. It runs locally and exits. No hosting or Python packages needed.

1. Visit [Discord Developer Portal](https://discord.com/developers/applications).
   Create **Wyft Setup**. Under **Bot**, use **Reset Token** and copy the bot
   token. Keep it private. No privileged intents are needed.
2. From the Wyft repository root run `py .github/discord/setup.py` in a local
   Windows terminal (or `python3 .github/discord/setup.py` with Python 3.10+).
   Paste the token at the hidden prompt. It is used in memory only.
3. In the browser, select the new server and authorize the bot. Return to the
   terminal, confirm the server and type `WYFT`. No Administrator permission needed.
4. At the prompt, enable Community in Discord using `#start-here` for rules and
   `#staff` for updates. Press Enter to finish. If Community is already enabled
   the script creates the forum immediately.
5. Pin the playtest post, check the member view, assign roles and remove the bot.
   Create an invite to `#start-here` with **Never** expiry and unlimited uses.

The script reuses matching names, leaves existing permissions and nonempty
channels alone, and does not move or delete channels. Discord's existing
`#general` may need dragging into The Tavern. The roles have no server-wide
management powers. Founder and Developer can post announcements; both roles
and Moderator can see new staff channels. Assign these only to trusted people.
The steps below are the manual setup alternative and the source of the messages.

**Server description**

```text
Find a playtest partner, get help and shape Wyft, the free WoW Forever addon for summons, portals, food, water and lockpicking.
```

## Channels and permissions

| Channel | Type | Who can post |
| --- | --- | --- |
| `#start-here` | Text, rules and downloads | Maintainers only |
| `#releases` | Text, release notes | Maintainers and the release webhook |
| `#general` | Text, conversation and ideas | Everyone |
| `#playtesting` | Text, find a second player | Everyone |
| `#help` | Forum, one post per question or bug | Everyone |
| `#staff` | Private text, moderation and Discord updates | Maintainers and moderators |

1. Create the text channels. For read-only channels, let `@everyone` view and
   read history but disable sending messages, creating threads and posting in
   threads. Make `#staff` private. Keep announcement permissions separate from
   moderation permissions.
2. In **Server Settings → Enable Community**, choose `#start-here` for rules
   and `#staff` for updates. Set default notifications to mentions only.
3. Create `#help` as a forum. Suggested tags: `Install`, `Discovery`, `Booking`,
   `UI & fonts`, `Bug`, `Solved`. Paste the help template into Post Guidelines.
4. Use Discord's role preview to check what a regular member sees. Create
   an invite to `#start-here` with **Never** expiry and unlimited uses for
   the website, GitHub and CurseForge. Test it while signed out.

## Paste into #start-here

```text
**Welcome to Wyft!**
Need a summon, a city portal, supplies or a lock opened? Wyft lets you compare offers and choose a player. Discord membership is optional. No role buys priority in the addon.

**Get started**
1. Download the Wyft ZIP attached to a release (not “Source code”):
   <https://github.com/Erzath/Wyft/releases>
2. Extract it so you have Interface\AddOns\Wyft\Wyft.toc, then restart WoW Forever.
3. Type `/wyft` to browse, `/wyft offer` to list, or `/wyft config` to change themes and fonts.

An empty board can mean nobody is advertising yet. Find a partner in #playtesting or ask in #help.

**House rules**
• Be kind. Discuss bugs and behavior without naming and shaming players.
• No spam, unsolicited promotions, real-money trades or paid placement.
• Keep account details, private chats and other players' names out of screenshots.
• Report security issues privately: <https://github.com/Erzath/Wyft/security/advisories/new>

Read the code and ranking rules: <https://github.com/Erzath/Wyft>
```

## Pin in #playtesting

```text
**Looking for a test partner?** Post your region, realm, faction, available time with time zone, service and whether you can offer or book.

Example: EU • [realm] • Horde • 19:00 server time • Mage offering free water • need one customer.

Both players: open `/wyft` and check for “Channel joined.” Provider: post a free service using `/wyft offer`. Customer: wait about 20 seconds, book, cancel, then book again. Check that both players see the same price and queue position. Try Ready or Invite and mark Done after the service.

Let us know what worked. If something went wrong, post in #help with both players' versions.
```

## #help post guidelines

```text
Title: What happened? Example: “Portal listing missing after changing zones”
Wyft version and WoW Forever build:
Service and role (provider or customer):
Steps to reproduce:
Expected / actual result:
Channel status on both clients, if relevant:
For visual issues: theme, font, window scale and other UI addons:
Optional: Lua error or screenshot with names and private chat removed.
```

## Optional release notifications

Create a webhook for `#releases` in **Server Settings → Integrations → Webhooks**.
In [GitHub webhook settings](https://github.com/Erzath/Wyft/settings/hooks),
choose **Add webhook**, paste the Discord webhook URL with `/github` appended,
select `application/json`, then **Let me select individual events → Releases**
only. Keep the webhook URL private; only the server invite belongs on public pages.

[Community setup](https://support.discord.com/hc/en-us/articles/360047132851) ·
[Invites](https://support.discord.com/hc/en-us/articles/208866998) ·
[GitHub webhooks](https://support.discord.com/hc/en-us/articles/228383668)
