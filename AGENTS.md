# AGENTS.md

Natter Forever adds optional chat fixes to WoW Retail (Interface 120107) and WoW: Forever (Interface 16001).
The game's chat window can show short channel names, class colours and levels, item icons, folded repeats, mentions,
clickable web links, whisper tabs with an unread count, a last-grouped line, a player card and a bag item picker.
Every option starts off. The ZIP embeds the release of ForeverCore pinned in `tools/forever-core.txt`.
Listing it in `## OptionalDeps` lets the addon explain a missing core. `Core/Require.lua` stops the addon with one
on-screen line when the loaded core lacks a member this addon calls (`ForeverCore.Register`, `SettingsSections`),
never by version. Players install the zip the BigWigs packager builds on a `v*` tag.

## Commands

```sh
python3 tools/doctor.py             # first on a new machine: every tool pin, with a fix for each problem
python3 tools/gate.py               # the fast local gate: format, lint, typecheck, specs, assets, changelog, rules
python3 tools/gate.py --changed     # only the steps the diff against origin/main reaches
```

`gate.py` loads ForeverCore from `$FOREVER_CORE`, else `../forever-core`: set it in a worktree. CI runs the same checks
plus the simulator (`tools/forever_sim`), LuaLS, the package build, actionlint, zizmor and gitleaks. After a text
change, `python3 -m tools.phrases --write`. A change's player-facing notes go in `changes/<issue>.md`; only the release
commit edits `CHANGELOG.md` (`python3 tools/changelog.py release X.Y.Z`). Release: `.agents/skills/release/SKILL.md`.

CI fetches both simulator builds and runs each scenario on both clients, including on the packaged addon.
Set `FOREVER_SIM_FLAVOR` to `retail` or `forever` to run a single client locally. After installing the pinned annotations,
run `python3 tools/check_retail_client.py` against the Retail simulator cache to check client names and fonts.

## Layout

- `Core/Core.lua` has `ns.Feature`/`ns.On`/`ns.Init`; every feature file registers through it, naming its settings
  page and heading (`UI/Settings.lua` lists them in order). A new file goes in `NatterForever.toc` or never runs (Lua 5.1,
  no `require`).
- `Chat/` holds the feature modules and `Chat/Shared.lua`, the one place the client's message-filter seam and the
  docked chat frames are reached. `UI/`: settings, `UI/Art.lua`, `UI/Keys.lua`. `Core/`: startup, the shared warning,
  secret reads, the report lines and the settings import from Tweaks Forever.
- `Locales/enUS.lua` is keyed by the English text. `Data/Credits.lua` is generated from `THIRD_PARTY.md`.
- `tools/forever_tools/` and `tools/forever_sim/` are vendored: never edit them here.

## Rules

- Use one TOC, one ZIP and one CurseForge project. Use `[AllowLoadGameType standard]` for Retail files
  and `[AllowLoadGameType camelot]` for Forever files. Both clients match `mainline`. `Core/Retail.lua` sets
  `ns.isRetail`. The pinned ForeverCore has no `flavor` field. See `docs/retail.md` for each chat option.
- Every option is off by default until the player turns it on. A feature another loaded addon already provides is
  greyed out with that addon named, never run alongside it.
- Never touch Blizzard's Lua state (WFA-38): no `hooksecurefunc(object, ...)`, replaced method or field written on a
  Blizzard table. Hook scripts and global functions only, as `Chat/Shared.lua` does for `FCF_SetTemporaryWindowType`.
- Player-visible text goes through `L["whole sentence"]`, or a Blizzard GlobalString that says exactly the same;
  `ns.Feature` text stays plain English and is translated in `UI/Settings.lua`.
- A value the client may keep secret is read through `ns.Readable`, and a tooltip is drawn only when `ns.Usable`
  says so. `tools/lint_secret.py` refuses an unguarded read unless its line says why it is safe.
- Never stretch art: inline atlas markup goes through `UI/Art.lua` (`Art.Markup`); a line that draws a texture itself
  says why its shape is right (`art-ok: reason`).
- New host globals go in `.luacheckrc`, with real types in `types/` where upstream lacks them. Never add a LuaLS
  globals allowlist.
- Specs are an offline harness with stubbed client APIs. Frames, menus, tooltips and the chat window are checked by
  hand in game; the PR lists what was checked.
- Delete dead code in the same change: superseded paths, helpers without a reader, fields, locale keys, specs and docs
  no longer used.

## Core flows

Both clients run these flows. WFA-41 covers changes to them.

- The player types `/natterforever` and the Natter Forever page opens under Options > AddOns with its three headings and an option row per chat fix.
  `tests/sim/settings_scenario.lua`
- The player turns a chat fix on, reloads the client, and finds it still on with its saved value.
  `tests/sim/settings_reload_scenario.lua`
- A player who used the chat options in Tweaks Forever keeps their current settings once, and a later change there does not overwrite them.
  `tests/sim/import_scenario.lua`

## Standards

- `wow-forever-addon`: https://github.com/cjber/forever-core/tree/main/.agents/skills/wow-forever-addon (the WFA-*
  requirements every WoW: Forever addon meets: UI look, assets, README and store page, CI and releases)
- `repo-standards`: the RS-* requirements every cjber and agent-labs-dev repo meets; its `audit.py` checks this repo.
