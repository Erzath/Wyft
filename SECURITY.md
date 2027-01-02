# Wyft security policy

## Report a vulnerability privately

[Submit a private report to the Wyft maintainers](https://github.com/Erzath/Wyft/security/advisories/new)
or open **Security → Report a vulnerability** on the repository.
Please keep sensitive details out of public issues, pull requests and chat.

Include the Wyft version or commit, WoW client build, expected and observed
behavior, impact, and steps to reproduce using test characters. Redact player
names, account details and unrelated chat. Do not attach an entire
SavedVariables folder or share credentials.

Use private reporting for issues such as forged booking updates, unexpected
disclosure of player data, or a compromised release. For ordinary gameplay
bugs or feature requests, use [Issues](https://github.com/Erzath/Wyft/issues).

## Supported versions

Fixes target `main` and the next release. Please use the
[latest stable release](https://github.com/Erzath/Wyft/releases/latest) and include
the affected version even if you cannot test the newest build.

## Data and trust boundaries

Wyft advertises services, prices, queue lengths, zones and landmarks over
an in-game channel. Booking updates use addon whispers. Treat listings as
public and self-reported. Verify the other player and the price before trading.

Per-character `WyftDB` data includes saved prices, provider totals and up to
100 completed bookings with character names, places, quoted prices and times.
Wyft does not send this history to a Wyft server. Redact it before sharing logs.

Explicitly published travel reviews share the author's character, subject,
role, score, optional outcome and timestamp with the scoped marketplace.
Online lookups disclose the subject and role. Clients attribute votes to the
chat sender, but cannot independently verify bookings, accounts or payments.
Private notes, private scores and avoids are never included in reviews.
