-- The same walks run on both clients in CI and on the packaged addon. A local run can select one.
return function(register, addon)
	local function Namespace(sim)
		for _, entry in ipairs(sim.loader.addons) do
			if entry.name == addon then
				assert((entry.ns.isRetail == true) == (sim.flavor == "retail"), "wrong client files loaded")
				return entry.ns
			end
		end
		error(addon .. " did not load")
	end

	local function Walk(name, run)
		local selected = os.getenv("FOREVER_SIM_FLAVOR")
		for _, flavor in ipairs(selected and { selected } or { "forever", "retail" }) do
			register(flavor .. " " .. name, { flavor = flavor }, function(sim)
				sim:foreverCore()
				run(sim)
			end)
		end
	end

	return Walk, Namespace
end
