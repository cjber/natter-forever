---@meta

-- Client members the pinned Retail annotations omit or type differently, only the parts Natter Forever reads.

-- The label of the game's own Chat Timestamps setting (Settings > Social).
---@type string
TIMESTAMPS_LABEL = ""

-- The chat dock the game's own frames sit in (Blizzard_ChatFrameBase).
---@type Frame
GENERAL_CHAT_DOCK = nil

-- A chat frame's own fields, set in Lua by FloatingChatFrame.lua, which the generated class omits.
---@class ScrollingMessageFrame
---@field name? string the window's display name, set by FCF_SetWindowName
---@field isTemporary? boolean a temporary window the client opened for one partner
---@field chatType? string what the window receives, such as WHISPER
---@field chatTarget? string the partner or channel it is dedicated to
---@field editBox? EditBox the box the client made for this window (FloatingChatFrame.xml)

-- Retail ChatFrameUtil checks both Streamer Mode and the destination window's docking state.
---@param cvar string
---@param chatFrame ScrollingMessageFrame
---@return boolean
function ChatFrameUtil.IsMaskingEnabled(cvar, chatFrame) end

-- The relative time strings the friends list's own formatter uses (Blizzard_SharedXML/TimeUtil.lua).
---@type string
LASTONLINE_SECS = ""
---@type string
LASTONLINE_MINUTES = ""
---@type string
LASTONLINE_HOURS = ""
---@type string
LASTONLINE_DAYS = ""
-- The friends list's formatter, loaded with Blizzard_FriendsFrame, which the card uses when it is there.
---@class CFFriendsListUtil
---@field GetRelativeTimeText? fun(timestamp: number): string
---@type CFFriendsListUtil
FriendsListUtil = nil

-- The client's autocomplete popup (Blizzard_AutoComplete), which owns the same keys while it shows.
---@class AutoCompleteBox : Frame
---@field parent? EditBox the edit box it is attached to, set by AutoComplete_Update

-- The client's custom-link registry (Blizzard_SharedXML/LinkUtil.lua), which handles a registered link type before
-- the item tooltip. The response enum's Handled value is its own.
---@class CFLinkUtil
---@field RegisterLinkHandler? fun(kind: string, handler: fun(link: string, text: string, linkData: table?): integer?)
---@type CFLinkUtil
LinkUtil = nil
---@class CFLinkProcessorResponse
---@field Handled integer
---@type CFLinkProcessorResponse
LinkProcessorResponse = nil

-- The chat edit box's own Tab handler, which ChatFrameEditBoxMixin:OnTabPressed calls through securecall. The client
-- leaves the global as the hook point for addons, and every edit box's Tab runs through it.
---@param editBox EditBox
---@return boolean?
function ChatEdit_CustomTabPressed(editBox) end

-- Tweaks Forever's account saved variables, read once for the chat settings this addon took over.
---@type table<string, any>?
TweaksForeverDB = nil
-- Tweaks Forever's per-character saved variables, read once for this character's player records.
---@type table<string, any>?
TweaksForeverCharDB = nil

-- Retail ForbiddenAspectConstantsDocumentation and SimpleFrameScriptObjectAPIDocumentation.
---@enum Enum.ForbiddenAspect
Enum.ForbiddenAspect = { ScriptBindings = 2, ScriptedInput = 64 }

---@class FrameScriptObject
---@field HasAnyForbiddenAspects fun(self: FrameScriptObject, aspects?: Enum.ForbiddenAspect): boolean
