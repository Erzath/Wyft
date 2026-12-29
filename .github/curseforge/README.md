# Wyft · CurseForge submission

Project **1917804** · [Author dashboard](https://authors.curseforge.com/#/projects/1917804/description) · [CurseForge preview](https://www.curseforge.com/wow/addons/wyft-summons-portals-more/preview)

| Field | Value |
| --- | --- |
| Game / class | World of Warcraft / Addons |
| Project name | Wyft - Summons, Portals & More |
| Summary | Find Warlock summons, Mage portals, food and water, or Rogue lockpicking in WoW Forever. Compare prices and queues, then book in game. |
| Main category | Chat & Communication |
| Additional categories | Warlock, Mage, Rogue |
| Logo | [Download Wyft.png (512 × 512)](https://raw.githubusercontent.com/Erzath/Wyft/main/.github/curseforge/Wyft.png) |
| License | GNU General Public License version 3 only (GPL-3.0-only) |
| Source | https://github.com/Erzath/Wyft |
| Issues | https://github.com/Erzath/Wyft/issues |
| Website | https://erzath.github.io/Wyft/ |

## Description to paste

**Wyft is a free player services board for WoW Forever.** Type `/wyft` to browse offers from other Wyft users. Search by city or landmark, set a maximum price, and choose a provider. Sort by lowest price or shortest queue. Exact ties are shuffled locally. No paid placement or developer priority.

**What can I book?**

- Warlocks: a summon to the listed location.
- Mages: a portal from the meeting point to a named city, or a bundle of food, water, or both. A combo of 20 includes 20 food and 20 water.
- Rogues: one lock at a time. Filter by the skill your lock requires.

**Offering a service?** Type `/wyft offer` to choose a service, landmark and price. Set the price to zero for free offers. Manage your queue with Invite or Ready, and mark completed bookings in your local history. You can also add a customer who whispered you with `/wyft add Name`.

Wyft uses in-game addon messages over one temporary channel and whispers. Listings are self-reported. Players handle all spells, trades and payments. No external account or additional addon is required.

**Alpha playtest:** For your first booking, install Wyft with a friend on the same realm and faction. Live discovery and party invitations still need testing. Please report issues with your game build, Wyft version and steps to reproduce.

## First file

In **Files**, upload the [latest Wyft ZIP](https://github.com/Erzath/Wyft/releases) directly. Choose **Alpha**, **WoW Forever**, **1.60.1** and **1.60.2** (the targets in the TOC). No dependencies.

**Changelog:** First CurseForge alpha. Includes six service categories, price and queue sorting, booking and cancellation, skill filtering, local history, GPLv3 license and security policy.

Uploading a file submits the project for moderation. [Alpha-only projects do not sync to the CurseForge app](https://support.curseforge.com/support/solutions/articles/9000197242-file-project-types-and-additional-fields). Publish a tested Beta or Release for app distribution.

## Later uploads from GitHub

1. Save the numeric project ID as `CURSEFORGE_PROJECT_ID` in [Actions variables](https://github.com/Erzath/Wyft/settings/variables/actions).
2. Generate a [CurseForge author API token](https://authors.curseforge.com/#/settings/api-tokens) and save it directly as `CURSEFORGE_TOKEN` in [Actions secrets](https://github.com/Erzath/Wyft/settings/secrets/actions). Never commit the token.
3. Run [Upload to CurseForge](https://github.com/Erzath/Wyft/actions/workflows/curseforge.yml) from `main` with an existing GitHub release tag. Preview checks the release ZIP and metadata without uploading. Uncheck preview to submit once per new version. Do not resubmit files already uploaded manually.
