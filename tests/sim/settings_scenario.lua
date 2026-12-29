-- luacheck: read globals scenario ADDON
-- Core flow: the player types /natterforever and the Natter Forever page opens under Options > AddOns with its three
-- headings and a row for every option.
local Walk, Namespace = dofile("tests/sim/clients.lua")(scenario, ADDON)

Walk("The Natter Forever settings page opens from /natterforever with every option", function(sim)
	local G = sim.G
	-- The client opens the panel itself: a C function that calls SettingsPanel:OpenToCategory.
	sim.impl["C_SettingsUtil.OpenSettingsPanel"] = function(categoryID)
		G.SettingsPanel:OpenToCategory(categoryID)
	end
	sim:login()
	local ns = Namespace(sim)
	assert(#ns.features == 13, "all thirteen chat options are declared")

	local category
	for _, candidate in ipairs(G.SettingsPanel:GetAllCategories()) do
		if candidate:GetName() == "Natter Forever" then
			category = candidate
		end
	end
	assert(category, "Natter Forever is under Options > AddOns")

	sim:slash("/natterforever")
	sim:advance(0.2)
	assert(G.SettingsPanel:IsShown(), "the settings panel is open")

	local layout = G.SettingsPanel:GetLayout(category)
	assert(layout and layout:IsVerticalLayout(), "the page is the client's own vertical list")
	local box = G.SettingsPanel:GetSettingsList().ScrollBox
	local count = box:GetDataProvider():GetSize()
	-- Three headings and one row per option; the timestamps row is a button and the rest are check boxes.
	assert(count >= #ns.features + 3, "every heading and option has a row")
	sim:expectNoErrors(ADDON)
end)
