<p align="center"><img src="https://raw.githubusercontent.com/cjber/natter-forever/main/media/icon-400.png" width="96" alt=""></p>

<h1 align="center">Natter Forever</h1>

<p align="center">
Optional chat fixes for WoW Retail and WoW: Forever.<br>
<a href="https://github.com/cjber/natter-forever/actions/workflows/ci.yml"><img src="https://github.com/cjber/natter-forever/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
<a href="https://github.com/cjber/natter-forever/releases/latest"><img src="https://img.shields.io/github/v/release/cjber/natter-forever" alt="Latest release"></a>
<br><br><a href="https://github.com/sponsors/cjber"><img src="docs/github-sponsors-button.png" alt="Sponsor me on GitHub"></a> <a href="https://ko-fi.com/cjber"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi"></a>
</p>

Use one download for WoW Retail and WoW: Forever. Shorten channel names, colour names by class, add item icons
or give each conversation its own whisper tab. Every option starts off. Choose what you want under
Options > AddOns > Natter Forever.

On Retail, Natter leaves restricted chat alone and skips lines the game keeps private when saving history.
Saved whispers and group messages follow your current Streamer Mode settings, even after a reload.
Natter hides the whole saved line when a message or Battle.net name could be masked. If the chat type
is unknown, any message or Battle.net name mask active in that window hides the line.
See [how each option works on Retail](docs/retail.md).

<p align="center">
<img src="https://raw.githubusercontent.com/cjber/natter-forever/main/docs/screenshots/lead.png" width="470" alt="The chat window with short channel names, class-coloured names, item icons, a folded repeat, a mention, a web link and a whisper tab with an unread count">
</p>

<p align="center">Generated preview: short channel names, class colours with levels, item icons, a repeat folded to x3, a marked mention, a web link and an unread whisper count.</p>

<p align="center">
<img src="https://raw.githubusercontent.com/cjber/natter-forever/main/docs/screenshots/whispers.png" width="470" alt="A whisper tab showing an unread count">
</p>

<p align="center">Each person who whispers you gets a tab with an unread count.</p>

<p align="center">
<img src="https://raw.githubusercontent.com/cjber/natter-forever/main/docs/screenshots/playercard.png" width="470" alt="The player card over a name in chat, showing race, class and whisper count">
</p>

<p align="center">Hover a name for their level, race, class and how many whispers you have exchanged.</p>

<p align="center">
<img src="https://raw.githubusercontent.com/cjber/natter-forever/main/docs/screenshots/bagpicker.png" width="470" alt="The bag item picker listing matching items under the chat box">
</p>

<p align="center">Type [ and a few letters to link an item from your bags.</p>

<p align="center">
<img src="https://raw.githubusercontent.com/cjber/natter-forever/main/docs/screenshots/weblink.png" width="480" alt="The copy box open on a web address from chat">
</p>

<p align="center">Click a web link to copy it.</p>

## Features

- **Short channel names.** Numbered channels show just their name, so `[2. Trade - City]` reads `[Trade]` and `[4. LookingForGroup]` reads `[LFG]`. Guild, officer, party, raid, instance and raid warning lines read `[G]`, `[O]`, `[P]`, `[PL]`, `[R]`, `[RL]`, `[RW]`, `[I]` and `[IL]`. Clicking a channel name still works.
- **Class colours and levels.** Player names take their class colour, and the level follows in grey when the game knows it exactly from your group, guild, friends, `/who`, your target or the player under your mouse.
- **Chat timestamps.** A row opens the game's own Chat Timestamps setting, where you pick the format or turn it off. Natter Forever does not change timestamps itself.
- **Item icons in chat.** A small picture of the item appears before each item link in chat. Quest, spell and other links are left alone.
- **Fold repeated messages.** When the same player posts the same text in the same chat within two minutes, the earlier line is removed and the new line ends with a grey count, such as `x3`.
- **Mention marker.** A line from another player that names your character as a whole word gets a small chat icon at its start and your name in the game's normal colour. No sound plays.
- **Clickable web links.** A web address in chat shows as a light blue link. Clicking it opens a small box with the address selected, ready to copy.
- **Whisper tabs.** Every person who whispers you gets their own tab, using the game's own New Whispers setting. Turning this off puts your previous setting back.
- **Unread whispers on tabs.** A whisper tab you are not reading shows how many whispers have arrived since you last opened it, such as `(3) Thrall`.
- **Last grouped with.** A whisper window starts with a grey line saying when you last grouped with that player and where, from what this character has seen.
- **Player card on hover.** Hovering a player's name shows their level, race and class when the game knows them, their guild and zone, when you last grouped with them, and how many whispers you have exchanged.
- **Link items from your bags.** Type `[` and a few letters in any chat box to list matching bag items. Up and Down or Tab and Shift-Tab choose one, Enter puts the link in and sends the line, and a click puts it in so you can keep typing.
- **Chat history after a reload.** Natter saves up to 128 lines per docked window for this character. In a standard 128-line window, the `Before your /reload` divider leaves room for up to 127 saved messages. New messages take priority.

## Install

1. Download the latest [release](https://github.com/cjber/natter-forever/releases/latest).
2. Extract `NatterForever` into the `Interface/AddOns/` folder of each game you play.
3. Start the game, or type `/reload` if you are already in it.

ForeverCore is bundled in the release. You do not need to install it separately.

## Usage

Open the settings with `/natterforever`, the addon compartment, or Options > AddOns > Natter Forever.

- `/natterforever` opens the settings.
- `/natterforever report` shows a report to copy into a bug report.
- `/natterforever issue` opens a ready-made GitHub issue.

For a bug report, paste `/natterforever report`. The report shows which chat options differ from their defaults and which
are standing down for another addon.

Translated into German, Spanish, French, Korean, Portuguese, Russian and Chinese. Corrections are welcome through the
[translation form](https://github.com/cjber/natter-forever/issues/new?template=translation.yml).

## Works alongside

Natter Forever stands down for the addons that already do the same job, and names them in the setting's tooltip:

- **Prat 3.0** for short names, class colours, item icons, folded repeats, mentions, web links, whisper tabs, unread counts, last grouped, chat history.
- **Chattynator** for short names and chat history.
- **WIM** for whisper tabs, unread counts and last grouped.

The bag item picker has no conflict: Prat completes player names and commands, not bag items, so the two run together.

<!-- forever-family:start -->

## The Forever addons

Each one works on its own, and they work together when you install more than one.

| Addon | What it does | Issues |
|---|---|---|
| [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) | Plans journeys on foot, by air, by sea and through portals, with directions in the tracker. | [Issues](https://github.com/cjber/shortest-path-forever/issues) |
| [Adventure Guide Forever](https://www.curseforge.com/wow/addons/adventure-guide-forever) | Suggests quests for your level and routes you from one to the next. | [Issues](https://github.com/cjber/adventure-guide-forever/issues) |
| [SkillUp Forever](https://www.curseforge.com/wow/addons/skillup-forever) | Shows skill-up chances, recipe costs and levelling routes in the Professions window. | [Issues](https://github.com/cjber/skillup-forever/issues) |
| [Legacy Forever](https://www.curseforge.com/wow/addons/legacy-forever) | Shows your unfinished Legacy challenges on the world map and tracks the ones you choose. | [Issues](https://github.com/cjber/legacy-forever/issues) |
| [Tweaks Forever](https://www.curseforge.com/wow/addons/tweaks-forever) | Adds quest automation, rare alerts and merchant options to the game's settings. | [Issues](https://github.com/cjber/tweaks-forever/issues) |
| [Field Guide Forever](https://www.curseforge.com/wow/addons/field-guide-forever) | Keeps a cosmetic journal of the creatures you kill, zone by zone. | [Issues](https://github.com/cjber/field-guide-forever/issues) |
| [Commissions Forever](https://www.curseforge.com/wow/addons/commissions-forever) | Lists your commission turn-ins, the materials in your bags and the next NPC to visit. | [Issues](https://github.com/cjber/commissions-forever/issues) |
| [Macro Assist Forever](https://www.curseforge.com/wow/addons/macro-assist-forever) | Adds a macro window with every macro in one list, a mono editor with live checks, and history. | [Issues](https://github.com/cjber/macro-assist-forever/issues) |

Bug reports, feature requests and pull requests are welcome on each addon's GitHub. Everyone whose report or idea ships is thanked by name on the Thanks page in game, in the store page and in the changelog, unless they ask not to be.

For help, ideas and each day's release notes, join [cjber's Workshop on Discord](https://discord.gg/FpHugGxRJY).

<!-- forever-family:end -->

## Development

```sh
python3 tools/doctor.py
python3 tools/gate.py
```

The gate runs StyLua, luacheck, the offline specs, the asset and copy rules, and the changelog check. CI runs the same
checks plus LuaLS, the client simulator, actionlint, zizmor and gitleaks.

## Credits

<!-- forever-credits:start -->

Thanks to Mouchoir and everyone who reported a bug or asked for a feature.

<!-- forever-credits:end -->

## Licence

GPL-3.0-or-later. See [LICENSE](LICENSE).
