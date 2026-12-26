-- ============================================================================
-- SFPDFR - core/Stations.lua (Interactive Police Precincts across Bay Area)
-- Approach any precinct (< 16m) and press [E] to open Station Duty Menu!
-- ============================================================================

SFPDFR_Stations = {
	InteractRadius = 16.0,
	List = {
		{
			id = "sfpd_civic",
			name = "SFPD Civic Center HQ",
			district = "Civic Center, San Francisco",
			x = 1153.6, y = 513.2, z = 22.0
		},
		{
			id = "sfpd_embarcadero",
			name = "SFPD Downtown Precinct",
			district = "Embarcadero, San Francisco",
			x = 1365.0, y = 120.0, z = 8.5
		},
		{
			id = "opd_hq",
			name = "Oakland PD Headquarters",
			district = "City Hall, Oakland",
			x = -2288.2, y = -346.8, z = 15.0
		},
		{
			id = "sfpd_mission",
			name = "SFPD Mission Station",
			district = "Mission District, San Francisco",
			x = 430.0, y = -620.0, z = 16.5
		}
	}
}

function SFPDFR_Stations:GetNearest()
	local okPly, plyId = pcall(GetLocalPlayerEntityId)
	if not okPly or not plyId or plyId == GetInvalidEntityId() then
		return self.List[1], 9999
	end
	local _, px = pcall(GetEntityPosition, plyId, 0)
	local _, py = pcall(GetEntityPosition, plyId, 1)
	px, py = px or 0, py or 0

	local best, bestDist = self.List[1], 999999
	for _, st in ipairs(self.List) do
		local dx, dy = st.x - px, st.y - py
		local d = math.sqrt(dx * dx + dy * dy)
		if d < bestDist then
			best, bestDist = st, d
		end
	end
	return best, bestDist
end

function SFPDFR_Stations:RouteToNearest()
	local st, dist = self:GetNearest()
	if not st then return end
	if type(SetGPS3DTarget) == "function" then
		pcall(SetGPS3DTarget, st.x, st.y, st.z)
	end
	if SFPDFR_Notify then
		SFPDFR_Notify(string.format("GPS -> %s (%.0fm)", st.name, dist), "info")
	end
end

function SFPDFR_Stations:TeleportTo(stationIndex)
	local st = self.List[stationIndex or 1] or self.List[1]
	if not st then return end
	pcall(ScriptHook.Teleport, st.x, st.y, st.z + 1.0)
	if SFPDFR_Notify then
		SFPDFR_Notify("Comisaria: " .. st.name, "info")
	end
end
