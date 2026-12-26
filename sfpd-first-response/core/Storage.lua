-- ============================================================================
-- SFPDFR - core/Storage.lua (Independent persistent career storage)
-- Saves to ScriptHook/data/sfpd_career.lua (zero conflict with trainers)
-- ============================================================================

SFPDFR_Storage = {
	Data = {
		xp = 0,
		calls = 0,
		arrests = 0,
		stops = 0,
		autoDispatch = true,
		showStationHUD = true,
		lang = "es"
	}
}

local function GetCareerPath(forWrite)
	local candidates = {
		"ScriptHook/data/sfpd_career.lua",
		"bin/ScriptHook/data/sfpd_career.lua",
		"D:/[Juegos]/WATCH_DOGS2/bin/ScriptHook/data/sfpd_career.lua"
	}
	for _, p in ipairs(candidates) do
		local f = io.open(p, forWrite and "w" or "r")
		if f then
			f:close()
			return p
		end
	end
	return nil
end

function SFPDFR_Storage:Save()
	local path = GetCareerPath(true)
	if not path then return false end
	local f = io.open(path, "w")
	if not f then return false end
	local d = self.Data
	f:write("return {\n")
	f:write(string.format("\txp = %d,\n", math.floor(tonumber(d.xp) or 0)))
	f:write(string.format("\tcalls = %d,\n", math.floor(tonumber(d.calls) or 0)))
	f:write(string.format("\tarrests = %d,\n", math.floor(tonumber(d.arrests) or 0)))
	f:write(string.format("\tstops = %d,\n", math.floor(tonumber(d.stops) or 0)))
	f:write(string.format("\tautoDispatch = %s,\n", tostring(d.autoDispatch ~= false)))
	f:write(string.format("\tshowStationHUD = %s,\n", tostring(d.showStationHUD ~= false)))
	f:write(string.format("\tlang = %q\n", tostring(d.lang or "es")))
	f:write("}\n")
	f:close()
	return true
end

function SFPDFR_Storage:Load()
	local path = GetCareerPath(false)
	if not path then return false end
	local fn = loadfile(path)
	if not fn then return false end
	local ok, tbl = pcall(fn)
	if not ok or type(tbl) ~= "table" then return false end
	self.Data.xp = math.floor(tonumber(tbl.xp) or 0)
	self.Data.calls = math.floor(tonumber(tbl.calls) or 0)
	self.Data.arrests = math.floor(tonumber(tbl.arrests) or 0)
	self.Data.stops = math.floor(tonumber(tbl.stops) or 0)
	self.Data.autoDispatch = (tbl.autoDispatch ~= false)
	self.Data.showStationHUD = (tbl.showStationHUD ~= false)
	if type(tbl.lang) == "string" and (tbl.lang == "es" or tbl.lang == "en") then
		self.Data.lang = tbl.lang
	end
	return true
end

SFPDFR_Storage:Load()
