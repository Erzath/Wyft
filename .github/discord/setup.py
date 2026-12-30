"""One-time Wyft server setup. Run locally with Python 3.10+."""

import json
import re
import sys
import time
import webbrowser
from getpass import getpass
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


VIEW, SEND, HISTORY = 1 << 10, 1 << 11, 1 << 16
POST = SEND | (1 << 35) | (1 << 36) | (1 << 38)
PERMISSIONS = VIEW | POST | HISTORY | (1 << 4) | (1 << 28)  # Manage Channels and Roles
ROLES = {
    "Founder": 0xF1C453, "Developer": 0x41D4B6, "Moderator": 0xEF6262,
    "Alpha Tester": 0xF28842, "Warlock": 0x9482C9, "Mage": 0x69CCF0,
    "Rogue": 0xFFF569, "Community": 0xB8C1CC,
}


class Discord:
    def __init__(self, token):
        self.headers = {
            "Authorization": "Bot " + token,
            "Content-Type": "application/json",
            "User-Agent": "DiscordBot (https://github.com/Erzath/Wyft, 1.0)",
        }

    def __call__(self, route, data=None):
        body = json.dumps(data).encode() if data is not None else None
        req = Request("https://discord.com/api/v10" + route, body, self.headers)
        for _ in range(5):
            try:
                with urlopen(req, timeout=20) as response:
                    result = json.load(response)
                    if response.headers.get("X-RateLimit-Remaining") == "0":
                        time.sleep(float(response.headers.get("X-RateLimit-Reset-After", "1")))
                    return result
            except HTTPError as error:
                if error.code == 429:
                    time.sleep(float(json.load(error)["retry_after"]) + 0.2)
                    continue
                reason = {401: "Check the application bot token.",
                          403: "Check the bot's server permissions and role position."}
                raise RuntimeError(f"Discord HTTP {error.code} on {route}. "
                                   + reason.get(error.code, "Check the server and try again.")) from None
        raise RuntimeError("Discord is busy. Run setup again later.")


def overwrite(target, allow=0, deny=0, member=False):
    return {"id": target, "type": int(member), "allow": str(allow), "deny": str(deny)}


def setup(api, guild, bot_id):
    root = "/guilds/" + guild["id"]
    guide = Path(__file__).with_name("README.md").read_text(encoding="utf-8")
    welcome, playtest, help_text = [
        guide.split("## " + heading + "\n", 1)[1].split("```text\n", 1)[1].split("\n```", 1)[0]
        for heading in ("Paste into #start-here", "Pin in #playtesting", "#help post guidelines")
    ]
    roles = api(root + "/roles")
    channels = api(root + "/channels")
    ids = {}
    for name, color in ROLES.items():
        existing = [r for r in roles if r["name"] == name]
        if len(existing) > 1 or (existing and existing[0].get("managed")):
            raise RuntimeError("Resolve the conflicting role first: " + name)
        if existing:
            role = existing[0]
        else:
            role = api(root + "/roles", {"name": name, "color": color, "permissions": "0"})
            print("Created role:", name)
        ids[name] = role["id"]

    staff = [overwrite(guild["id"], deny=VIEW),
             overwrite(bot_id, VIEW | SEND | HISTORY, member=True)]
    readonly = [overwrite(guild["id"], VIEW | HISTORY, POST),
                overwrite(bot_id, VIEW | SEND | HISTORY, member=True)]
    for name in ("Founder", "Developer", "Moderator"):
        staff.append(overwrite(ids[name], VIEW | SEND | HISTORY))
        if name != "Moderator":
            readonly.append(overwrite(ids[name], SEND))

    def make(name, kind, parent=None, permissions=None, **extra):
        existing = [c for c in channels if c["name"].casefold() == name.casefold()
                    and (c["type"] == 4) == (kind == 4)]
        if existing:
            channel = existing[0]
            if len(existing) != 1 or channel["type"] != kind:
                raise RuntimeError(f"Name conflict: {name}. Rename the conflicting channel and rerun.")
            print("Keeping existing:", name)
            if permissions:
                print("  Existing permissions unchanged. Verify access manually.")
            return channel["id"], False
        payload = {"name": name, "type": kind, **extra}
        if parent:
            payload["parent_id"] = parent
        if permissions:
            payload["permission_overwrites"] = permissions
        channel = api(root + "/channels", payload)
        channels.append(channel)
        print("Created:", name)
        return channel["id"], True

    info, _ = make("Information", 4, permissions=readonly)
    tavern, _ = make("The Tavern", 4)
    workshop, _ = make("Workshop", 4)
    private, _ = make("Staff", 4, permissions=staff)
    start = make("start-here", 0, info, readonly)
    make("releases", 0, info, readonly)
    make("general", 0, tavern)
    play = make("playtesting", 0, tavern)
    make("staff", 0, private, staff)

    def post(target, text):
        channel, created = target
        route = f"/channels/{channel}/messages"
        if not created and api(route + "?limit=1"):
            return
        api(route, {"content": text, "allowed_mentions": {"parse": []}})

    post(play, playtest)
    if "COMMUNITY" not in guild.get("features", []):
        print("In Discord: Server Settings > Enable Community. Select #start-here for rules")
        print("and #staff for updates. This is required for the help forum.")
        input("Press Enter when done, or press Enter now to defer the forum: ")
        guild = api(root)
    if "COMMUNITY" in guild.get("features", []):
        tags = [{"name": tag} for tag in ("Install", "Discovery", "Booking", "UI & fonts", "Bug", "Solved")]
        help_id, _ = make("help", 15, workshop, topic=help_text, available_tags=tags)
        welcome = welcome.replace("#help", f"<#{help_id}>")
    else:
        print("Skipped #help. Enable Community and rerun to add it.")
    post(start, welcome.replace("#playtesting", f"<#{play[0]}>"))
    print("Done. Review permissions, assign trusted roles and pin the playtest post.")
    print("You can remove the setup bot from the server now.")


def main():
    if not sys.stdin.isatty():
        raise RuntimeError("Run interactively in a local terminal.")
    print("Wyft setup | Use a new Discord application dedicated to this server.")
    token = getpass("Bot token (hidden, not saved): ").strip()
    if not token:
        return
    api = Discord(token)
    bot = api("/users/@me")
    if not bot.get("bot"):
        raise RuntimeError("A Discord application bot is required.")
    url = (f"https://discord.com/oauth2/authorize?client_id={bot['id']}"
           f"&scope=bot&permissions={PERMISSIONS}&integration_type=0")
    servers = api("/users/@me/guilds")
    if not servers:
        print("Authorize the bot for the new Wyft server in your browser:\n" + url)
        webbrowser.open(url)
        input("Press Enter after adding the bot: ")
        servers = api("/users/@me/guilds")
    if not servers:
        raise RuntimeError("No server found. Check that the bot was added and try again.")
    for i, server in enumerate(servers, 1):
        print(f"{i}. {server['name']} ({server['id']})")
    selection = input("Select server number [1]: ").strip() or "1"
    if not re.fullmatch(r"[0-9]+", selection) or not 1 <= int(selection) <= len(servers):
        return
    server = servers[int(selection)-1]
    print("Creates missing channels and roles. Existing Founder, Developer and Moderator")
    print("roles will have access to new staff channels; Founder and Developer can publish.")
    if input(f"Type WYFT to set up {server['name']} ({server['id']}): ").strip() == "WYFT":
        setup(api, server, bot["id"])


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, URLError, TimeoutError, EOFError, KeyboardInterrupt) as exc:
        sys.exit(f"Setup stopped: {exc}")
