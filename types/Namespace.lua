---@meta

-- The shared report title and feature registry (Core/Core.lua).
---@class CFFeature
---@field key string
---@field category string
---@field section string
---@field name string
---@field tooltip? string
---@field default boolean|string|number
---@field conflicts? CFConflict[]
---@field button? fun()
---@field buttonOnly? boolean a row that is only this button, with no setting of its own
---@field buttonText? string the button's label, "Open" when absent

-- Another addon already doing a feature's job.
---@class CFConflict
---@field addon string

---@class CFDatabase
---@field importedFromTweaks? boolean the settings were copied from Tweaks Forever once
---@field errors ForeverCaughtError[] ForeverCore's shared error journal: earlier sessions' errors, for the report
---@field log ForeverDebugLogStore ForeverCore's shared log ring: recent lines, for the report
---@field chatClassColorSaved? string the chatClassColorOverride CVar before this addon forced it on
---@field chatWhisperModeSaved? string the whisperMode CVar before this addon forced popout
---@field [string] boolean|string|number|ForeverCaughtError[]|ForeverDebugLogStore

---@class CFCharacterDatabase
---@field chatHistory? table<string, CFChatHistoryLine[]>
---@field chatPlayers? table<string, CFChatPlayer> the players this character has grouped or whispered with
---@field movedHistoryFromTweaks? boolean this character has logged in with Tweaks Forever loaded beside this addon

---@type CFDatabase
NatterForeverDB = nil
---@type CFCharacterDatabase
NatterForeverCharDB = nil
-- What this addon saved under its first name, Chat Forever; read once by ns.MoveFromChatForever.
---@type CFDatabase?
ChatForeverDB = nil
---@type CFCharacterDatabase?
ChatForeverCharDB = nil

-- A saved chat line: the rendered text and its colour (Chat/History.lua).
---@class CFChatHistoryLine
---@field event? string Retail chat event, empty for plain lines and absent when unknown
---@field text string
---@field r number
---@field g number
---@field b number

-- One player this character has grouped or whispered with (Chat/PlayerRecord.lua), keyed by the case-folded short
-- name. Nothing here is sent to other players.
---@class CFChatPlayer
---@field time? number when this character last grouped with the player
---@field zone? string where that group was, when the client gave it
---@field whispers? integer whispers between this character and the player, sent and received
---@field seen? number when the record was last written, which decides which record the cap drops

-- One item in the bags, as Chat/BagLinks.lua reads it from the container: one row per distinct item ID.
---@class CFChatBagItem
---@field id integer
---@field name string
---@field lower string the name lower-cased, for the typed substring
---@field link string the item's own hyperlink
---@field icon integer? the client's FileDataID for its icon
---@field quality integer? the item's quality, which colours its name

---@class CFChatBagRow : Button
---@field icon Texture
---@field text FontString
---@field highlight Texture the client's own bag list selection highlight

---@class CFArt
---@field Markup fun(atlas: string, height: number): string

---@class CFNamespace
---@field Credits ForeverCreditsData the player credits Data/Credits.lua generates for the shared Thanks page
---@field broken? boolean true when ForeverCore is missing a member this addon calls, so the addon's own files stop
---@field ForeverRequire fun(ready: boolean, slash?: table): boolean the shared out-of-date warning, from Core/ForeverRequire.lua
---@field Slash { key: string, [integer]: string } the slash words a stopped addon still answers
---@field ReportTitle string the localized title shown by ForeverCore's report window
---@field ReportLines fun(): string[] Natter Forever's own lines in the report (Core/Report.lua)
---@field L table<string, string> English phrase to this locale's text; a missing one is the phrase itself
---@field db CFDatabase
---@field features CFFeature[]
---@field Art CFArt
---@field Chat CFChat
---@field ChatShortNames CFChatShortNames
---@field ChatClassLevels CFChatClassLevels
---@field ChatFoldRepeats CFChatFoldRepeats
---@field ChatItemIcons CFChatItemIcons
---@field ChatMentions CFChatMentions
---@field ChatWebLinks CFChatWebLinks
---@field ChatHistory CFChatHistory
---@field ChatPlayerRecord CFChatPlayerRecord
---@field ChatWhisperTabs CFChatWhisperTabs
---@field ChatLastGrouped CFChatLastGrouped
---@field ChatPlayerCard CFChatPlayerCard
---@field ChatBagLinks CFChatBagLinks
---@field EscapeCloses fun(frame: Frame)
---@field Feature fun(feature: CFFeature)
---@field RefreshConflicts fun()
---@field ConflictOf fun(key: string): string?
---@field Active fun(key: string): boolean
---@field SettingVariable fun(key: string): string
---@field OnSettingChanged fun(key: string, fn: function)
---@field On fun(event: WowEvent, fn: function)
---@field Init fun(fn: fun())
---@field ImportTweaks fun(db: CFDatabase, source: table<string, any>?): boolean
---@field ImportTweaksPlayers fun(char: table, source: table<string, any>?)
---@field ImportTweaksHistory fun(char: table, source: table<string, any>?)
---@field MoveFromChatForever fun(db: table, old: table<string, any>?)
---@field core ForeverCoreAddon this addon's shared services: its journal, log and report window
---@field isRetail? boolean
---@field GuildMembers fun(): (fun(): string?, number?, string?, boolean?)
---@field ChatRestricted fun(): boolean
---@field ReadableArgs fun(...: any): boolean
---@field Readable fun(value: any): any
---@field Usable fun(frame?: Frame): boolean
