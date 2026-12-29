---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end

-- Check the value before even testing its type. FrameScriptDocumentation distinguishes
-- access to a table from permission to read the fields inside it.
local function Accessible(value)
	if canaccessvalue and not canaccessvalue(value) then
		return false
	end
	return not (ns.isRetail and type(value) == "table") or canaccesstable(value)
end

-- A public message can have a private sender or GUID after a nil argument.
function ns.ReadableArgs(...)
	for index = 1, select("#", ...) do
		if not Accessible((select(index, ...))) then
			return false
		end
	end
	return true
end

---@generic T
---@param value T
---@return T?
function ns.Readable(value)
	if not Accessible(value) then
		return nil
	end
	return value
end

-- Whether a tooltip may be read and drawn on: false for nil and for one the client marks forbidden (a secure
-- tooltip), which raises on any method call. Every tooltip hook checks it first (tools/lint_secret.py).
---@param frame? Frame
---@return boolean
function ns.Usable(frame)
	frame = ns.Readable(frame)
	if not frame then
		return false
	end
	return not frame.IsForbidden or ns.Readable(frame:IsForbidden()) == false
end
