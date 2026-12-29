# Natter Forever on WoW Retail

WoW Retail 12.1.7 and WoW: Forever use the same download. All 13 options are available on both.
Type `/natterforever` to choose which ones to use. Each starts off.

When Retail restricts chat, Natter leaves the messages to the game. A readable message can still have a
private sender or identifier. Natter checks the whole event, including fields after a blank one, before
changing a line or recording a whisper. If a window is unavailable at logout, its saved history stays intact.

## Options

The references below are to Blizzard's Retail UI build `12.1.7.71586`, under `Interface/AddOns`.
Chat files are in `Blizzard_ChatFrameBase/Shared` or `Blizzard_ChatFrameBase/Mainline`.
Files ending in `Documentation.lua` are in `Blizzard_APIDocumentationGenerated`.

| Option | Retail | What the game provides and what Natter does | Blizzard source |
| --- | --- | --- | --- |
| Short channel names | Adapted | The game builds a clickable header after filtering. Natter checks the stored line again before shortening its label. | `Mainline/ChatFrameOverrides.lua:671-696`, `Blizzard_SharedXML/ScrollingMessageFrame.lua:95-108` |
| Class colours and levels | Adapted | Use the game's class colours. Read levels from public units, friends, search results and the guild's club roster, including later updates. | `Shared/ChatFrameUtil.lua:895-909,1238-1250`, `UnitDocumentation.lua:2474`, `ClubDocumentation.lua:433,500,611,1337-1354`, `FriendListDocumentation.lua:91,202` |
| Chat timestamps | Works as is | Open the game's Chat Timestamps control so the player chooses the format in one place. | `Blizzard_SettingsDefinitions_Frame/Social.lua:186-215` |
| Fold repeated messages | Adapted | Match readable event IDs and remove only the earlier matching line. | `Mainline/ChatFrameOverrides.lua:695-696`, `Blizzard_SharedXML/ScrollingMessageFrame.lua:30-50,814-816` |
| Item icons in chat | Adapted | Add an icon to readable item links in chat and loot messages when the icon is available. | `Mainline/ChatFrameOverrides.lua:324,417-418`, `Shared/ChatFrameFilters.lua:115-120`, `ItemDocumentation.lua:611` |
| Mention marker | Adapted | Check the message, sender and character name before looking for a whole word. | `Shared/ChatFrameFilters.lua:115-120`, `UnitDocumentation.lua:2489` |
| Clickable web links | Adapted | Turn readable addresses into links and check the address again when the player clicks to copy it. | `Blizzard_SharedXML/LinkUtil.lua:214-254`, `Shared/ChatFrameFilters.lua:144-173` |
| Chat history after a reload | Adapted | Keep up to 128 lines per docked window. Skip private text, colours and event data. Mask the whole saved line when its message or Battle.net name may be hidden. | `Shared/ChatFrameUtil.lua:1077-1185`, `Mainline/ChatFrameOverrides.lua:3,695-696`, `Blizzard_SharedXML/ScrollingMessageFrame.lua:20-38,737-753` |
| Whisper tabs | Works as is | Use the game's New Whispers setting and restore the player's choice when switched off. | `Blizzard_SettingsDefinitions_Frame/Social.lua:171-183`, `Mainline/FloatingChatFrame.lua:2899` |
| Unread whispers on tabs | Adapted | Filters run before the game selects the recipient window. Count only readable whispers for that tab's partner. Clear the count when the dock selects the tab or the game reuses the window. | `Mainline/ChatFrameOverrides.lua:324-330,374-383`, `Mainline/FloatingChatFrame.lua:816-858,908-950,2338-2355,2824-2849` |
| Last grouped with | Adapted | Save only readable names and places. Check the whisper target before adding the line. | `UnitDocumentation.lua:2489`, `InstanceDocumentation.lua:103,171`, `ZoneScriptDocumentation.lua:28`, `Mainline/FloatingChatFrame.lua:816-858` |
| Player card on hover | Adapted | Match the player link to the sender before using a readable GUID. Omit private identity fields and offline guild locations. | `Blizzard_SharedXML/LinkUtil.lua:197-204`, `PlayerScriptDocumentation.lua:847`, `ClubDocumentation.lua:1676-1689,1808-1825` |
| Link items from your bags | Adapted | Check the typed text, cursor, selected match and permission to edit before inserting the link. The game's Enter handler sends the line. | `ContainerDocumentation.lua:192-209`, `Shared/ChatFrameEditBox.lua:295-320,451-483`, `SimpleEditBoxAPIDocumentation.lua:87,335,646,668` |

## Client selection and privacy

`NatterForever.toc` lists interfaces `16001, 120107`. Retail loads `Core/Retail.lua` through `standard`.
Forever loads `Core/Forever.lua` through `camelot`. Both match `mainline`. See
`Blizzard_Settings_Shared/Blizzard_Settings_Shared.toc:12` and
`Blizzard_ChatFrameBase/Blizzard_ChatFrameBase.toc:13-15,36`.

- `Shared/ChatFrameFilters.lua:36-43,115-120` checks the decorated name or message. The raw whisper
  event also reaches addons directly. See `ChatInfoDocumentation.lua:2592` and `SecretPredicatesDocumentation.lua:67,132-137`.
- `FrameScriptDocumentation.lua:48-79` distinguishes access to a value from access to a table's contents.
  `RestrictedActionsDocumentation.lua:11-28,54-69,97-106` and `RestrictedActionsConstantsDocumentation.lua:31`
  describe permission checks and the chat restriction.
- `SimpleFrameScriptObjectAPIDocumentation.lua:180,242` and `ForbiddenAspectConstantsDocumentation.lua:14,19`
  cover forbidden frames, script hooks and scripted input. Natter has no chat send call.
