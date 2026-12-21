# AGENTS.md

Natter Forever is a WoW: Forever addon (Interface 16001) that brings optional chat fixes to the game's own chat
window: short channel names, class colours and levels, item icons, folded repeats, mentions, clickable web links,
whisper tabs with an unread count, a last-grouped line, a player card and a bag item picker. Every option is off until
the player turns it on. It needs ForeverCore (declared in `## OptionalDeps` so it can load and explain a missing core;
the release pinned in `tools/forever-core.txt` ships in the zip). `Core/Require.lua` stops the addon with one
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

The flows players rely on; WFA-41 says how a change to one ships.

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
