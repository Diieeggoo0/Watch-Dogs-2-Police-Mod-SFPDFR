-- ============================================================================
-- SFPDFR - core/SFPDCore.lua (v1.1.0 by Syntex Labs)
-- Real Dispatch Queue ([Y] Accept / [N] Decline), Legal & Illegal NPC
-- Interactions (ID Check, Non-Lethal Surrender, Cuff/Custody, Lethal Order,
-- Ticket, Release, Evacuate), Target Marking, 5 Ranks & Multi-Unit Backup.
-- ============================================================================

SFPDFR = {
	Version = "1.1.0",
	OnDuty = false,
	PendingCall = nil,
	ActiveCall = nil,
	MarkedTarget = nil,
	MarkedState = nil, -- "active" | "surrendered"
	MarkedLegal = nil, -- true (civilian) | false (criminal)
	LastStoppedVehicle = nil,
	LastTick = 0,
	LastDutyEnforce = 0,
	NextAutoCallTime = 0,
	SavedPreDutyModel = nil,
	SpawnedEntities = {},
	BackupUnits = {},
	MaxEntities = 14
}

SFPDFR.Ranks = {
	{
		level = 1,
		name = "Cadete SFPD",
		minXP = 0,
		outfit = "_W2CH_MOD_AVATARPRESETS_DONOTUSE.ULC_Police",
		outfitName = "Uniforme Oficial SFPD",
		vehicleKey = "Police.01",
		vehicleName = "Patrulla SFPD",
		ability = "Control 10-11, Rendicion, Arresto y Codigo 3",
		weapons = { "WD2_Weapon.Tasers.DedSecTaser", "WD2_Weapon.Pistols.P9mm" }
	},
	{
		level = 2,
		name = "Oficial de Patrulla",
		minXP = 150,
		outfit = "W2CH_MOD_fac_corruptcops.CorruptCops.Gunman_M_01",
		outfitName = "Oficial Tactico SFPD",
		vehicleKey = "Police.01.01_Oak",
		vehicleName = "Patrulla Oakland PD",
		ability = "Refuerzos SFPD (Patrulla IA y Companero)",
		weapons = { "WD2_Weapon.Tasers.DedSecTaser", "WD2_Weapon.Pistols.1911", "WD2_Weapon.Shotguns.SG590" }
	},
	{
		level = 3,
		name = "Sargento Interceptor",
		minXP = 400,
		outfit = "W2CH_MOD_fac_corruptcops.CorruptCops.ArmoredGunman_M_01",
		outfitName = "Sargento Blindado SFPD",
		vehicleKey = "Police.02",
		vehicleName = "Interceptor Policial SFPD",
		ability = "Bloqueo / Corte de Trafico (40m) + Interceptor",
		weapons = { "WD2_Weapon.Tasers.DedSecTaser", "WD2_Weapon.SMGs.R2000", "WD2_Weapon.AssaultRifles.Goblin" }
	},
	{
		level = 4,
		name = "Detective / FBI",
		minXP = 800,
		outfit = "_W2CH_MOD_AVATARPRESETS_DONOTUSE.BRONZE_PrivateEye",
		outfitName = "Gabardina Detective / FBI",
		vehicleKey = "Offroad.05.05_FBI",
		vehicleName = "SUV Tactico FBI",
		ability = "Escaner Policial ctOS (TagAll) + Refuerzo FBI",
		weapons = { "WD2_Weapon.Tasers.DedSecTaser", "WD2_Weapon.SMGs.SMG11", "WD2_Weapon.AssaultRifles.DedSecSpecOps" }
	},
	{
		level = 5,
		name = "Comandante SWAT",
		minXP = 1400,
		outfit = "_W2CH_MOD_AVATARPRESETS_DONOTUSE.GOLD_BlackOps",
		outfitName = "Comandante Tactico SWAT",
		vehicleKey = "Police.SWAT",
		vehicleName = "Blindado Tactico SWAT",
		ability = "Operativo SWAT Total (Blindado + Apoyo Pesado)",
		weapons = { "WD2_Weapon.Tasers.DedSecTaser", "WD2_Weapon.Shotguns.ACS12", "WD2_Weapon.SniperRifles.DedSecSniperTaser_DLC3", "WD2_Weapon.SniperRifles.ACE" }
	}
}

SFPDFR.Fleet = {
	{ key = "Police.01",               name = "Patrulla SFPD Estandar",   minRank = 1 },
	{ key = "Police.01.01_Oak",        name = "Patrulla Oakland PD",      minRank = 2 },
	{ key = "Traffic.Large_03.Police", name = "Furgoneta Policial",       minRank = 2 },
	{ key = "Police.02",               name = "Interceptor Policial",     minRank = 3 },
	{ key = "Police.02.02_Oak",        name = "Interceptor Oakland PD",   minRank = 3 },
	{ key = "Offroad.05.05_FBI",       name = "SUV Tactico FBI",          minRank = 4 },
	{ key = "Heavy.BoxVan_01.FBI",     name = "Furgon Vigilancia FBI",    minRank = 4 },
	{ key = "Police.SWAT",             name = "Blindado Tactico SWAT",    minRank = 5 },
	{ key = "Police.SWAT.SWAT_Oak",    name = "Blindado SWAT Oakland",    minRank = 5 },
	{ key = "Police.Boat",             name = "Lancha Guardacostas SFPD", minRank = 5 },
	{ key = "Heavy.Ambulance_01",      name = "Ambulancia (Paramedico)",  minRank = 1 },
	{ key = "Heavy.Firetruck",         name = "Camion de Bomberos",       minRank = 1 }
}

local FALLBACK_ZONES = {
	{ "Chinatown",          850.0,   240.0,  28.0 },
	{ "Embarcadero",       1390.0,   120.0,   8.0 },
	{ "Mission District",   430.0,  -620.0,  16.0 },
	{ "Downtown SF",        950.0,   -80.0,  15.0 },
	{ "Castro",            -180.0,  -690.0,  34.0 },
	{ "Pier 39",            920.0,   840.0,   6.0 },
	{ "Civic Center",       350.0,   -40.0,  22.0 },
	{ "Oakland Downtown", -2210.0,  -380.0,  16.0 }
}

local CRIMINAL_VEHICLES = {
	"Muscle.Retro_01_Lowrider.Retro_01_Lowrider_Tezcas",
	"Muscle.02.02_Bratva",
	"Muscle.Retro_05.Retro_05_Tezcas"
}

SFPDFR.CalloutTypes = {
	{
		id = "pursuit", code = "10-80",
		title = "Robo de Vehiculo / Persecucion",
		desc = "Intercepta el coche robado (G: Alto 10-11)",
		rewardXP = 90, rewardCash = 7500, rewardRep = 35, autonomous = true
	},
	{
		id = "shooting", code = "10-71",
		title = "Asalto / Tiroteo de Bandas",
		desc = "Acude a la escena: haz rendirse o abate",
		rewardXP = 110, rewardCash = 10000, rewardRep = 45, autonomous = false
	},
	{
		id = "suspect_veh", code = "10-32",
		title = "Vehiculo Sospechoso / Contrabando",
		desc = "Acercate y pulsa G para Control 10-11",
		rewardXP = 75, rewardCash = 6000, rewardRep = 30, autonomous = false
	},
	{
		id = "highspeed", code = "10-54",
		title = "Fuga a Alta Velocidad (Codigo 3)",
		desc = "Deten el vehiculo fugado a toda velocidad",
		rewardXP = 130, rewardCash = 12000, rewardRep = 50, autonomous = true
	},
	{
		id = "disturbance", code = "10-15",
		title = "Disturbio / Sospechoso en Zona",
		desc = "Identifica, haz rendirse sin morir o arresta",
		rewardXP = 85, rewardCash = 7000, rewardRep = 40, autonomous = false
	},
	{
		id = "ambush", code = "10-66",
		title = "Apoyo a Unidad / Emboscada",
		desc = "Responde en Codigo 3 y pide refuerzos",
		rewardXP = 150, rewardCash = 15000, rewardRep = 60, autonomous = false
	}
}

local function GetPlayer()
	local ok, plyId = pcall(GetLocalPlayerEntityId)
	if not ok or not plyId or plyId == GetInvalidEntityId() then return nil end
	return plyId
end

local function IsEntValid(ent)
	if not ent or ent == GetInvalidEntityId() then return false end
	if type(DoesEntityExist) == "function" then
		local ok, ex = pcall(DoesEntityExist, ent)
		if ok and ex == 0 then return false end
	end
	return true
end

local function TrackEnt(ent)
	if not ent or ent == GetInvalidEntityId() then return end
	table.insert(SFPDFR.SpawnedEntities, ent)
	while #SFPDFR.SpawnedEntities > SFPDFR.MaxEntities do
		local old = table.remove(SFPDFR.SpawnedEntities, 1)
		if old and old ~= GetInvalidEntityId() then pcall(RemoveEntity, old) end
	end
end

function SFPDFR:CleanupEntities()
	for i = #self.SpawnedEntities, 1, -1 do
		local e = self.SpawnedEntities[i]
		if e and e ~= GetInvalidEntityId() then pcall(RemoveEntity, e) end
		table.remove(self.SpawnedEntities, i)
	end
	self.BackupUnits = {}
end

function SFPDFR:Notify(msg, kind)
	if type(SFPDFR_Notify) == "function" then
		SFPDFR_Notify(msg, kind)
	else
		pcall(ScriptHook.ShowNotification, tostring(msg or ""))
	end
end

function SFPDFR:GetCareer()
	return SFPDFR_Storage.Data
end

function SFPDFR:GetRankInfo()
	local c = self:GetCareer()
	local xp = math.floor(tonumber(c.xp) or 0)
	local cur, nxt = self.Ranks[1], self.Ranks[2]
	for i, r in ipairs(self.Ranks) do
		if xp >= r.minXP then
			cur = r
			nxt = self.Ranks[i + 1]
		end
	end
	return cur, nxt, xp
end

function SFPDFR:AddCareerXP(xpDelta, cashDelta, repDelta, reason)
	local c = self:GetCareer()
	local oldRank = self:GetRankInfo()
	c.xp = math.max(0, math.floor((tonumber(c.xp) or 0) + (tonumber(xpDelta) or 0)))
	SFPDFR_Storage:Save()

	if cashDelta and cashDelta > 0 then
		pcall(ScriptHook.SetProgression, 0, math.floor(cashDelta))
	end
	if repDelta and repDelta ~= 0 and type(AddReputationPoints) == "function" then
		pcall(AddReputationPoints, math.floor(repDelta))
		if type(DisplayReputationBar) == "function" then pcall(DisplayReputationBar) end
	end

	local newRank = self:GetRankInfo()
	if newRank.level > oldRank.level then
		self:Notify(string.format("ASCENSO SFPD! Nuevo rango: %s", newRank.name), "on")
		print("[SFPDFR] ASCENSO -> " .. newRank.name)
		if self.OnDuty then self:EquipRankLoadout(true) end
	elseif reason then
		self:Notify(string.format("%s (+%d XP | +$%d)", reason, math.floor(xpDelta or 0), math.floor(cashDelta or 0)), "on")
	end
end

function SFPDFR:ApplyPoliceFactions()
	local plyId = GetPlayer()
	if not plyId then return end
	if Affiliation and RelationShips then
		local friendRel = RelationShips["Friend"] or 8
		local threatRel = RelationShips["Threat"] or 4
		if Affiliation["Police"] then
			pcall(SetSquadRelationship, Affiliation["Police"], friendRel, plyId)
		end
		local gangs = { "T_13", "Bratva", "Boys", "Ridaz", "Wolves", "Prime_Eight" }
		for _, g in ipairs(gangs) do
			if Affiliation[g] then pcall(SetSquadRelationship, Affiliation[g], threatRel, plyId) end
		end
	end
	pcall(FelonySystemEnable, false)
	local policeId = (Fractions and Fractions["Police"]) or 0
	pcall(FelonyEndChaseOrSearch, plyId, policeId, 1)
	pcall(ScriptHook.ClearHeatLevel, policeId)
end

function SFPDFR:EquipRankLoadout(silent)
	local rank = self:GetRankInfo()
	pcall(ScriptHook.SetLocalPlayerGraphicKitModel, rank.outfit)
	if WeaponIDs then
		for _, wKey in ipairs(rank.weapons) do
			local wid = WeaponIDs[wKey]
			if wid then
				if type(AddItem) == "function" then pcall(AddItem, wid, 1) end
				pcall(ScriptHook.AddInventoryItem, wid, 1)
				if type(EquipItem) == "function" then pcall(EquipItem, wid) end
			end
		end
	end
	if type(LooterAddAmmo) == "function" then pcall(LooterAddAmmo) end
	if type(LooterAddBattery) == "function" then pcall(LooterAddBattery) end
	if not silent then
		self:Notify("Equipo reglamentario: " .. rank.name, "on")
	end
end

local function FrontPos(dist)
	local plyId = GetPlayer()
	if not plyId then return nil end
	local _, x = pcall(GetEntityPosition, plyId, 0)
	local _, y = pcall(GetEntityPosition, plyId, 1)
	local _, z = pcall(GetEntityPosition, plyId, 2)
	local _, yaw = pcall(GetEntityAngle, plyId, 2)
	local rad = math.rad(yaw or 0)
	local d = dist or 6.5
	return (x or 0) + math.cos(rad) * d, (y or 0) + math.sin(rad) * d, (z or 0) + 0.6
end

function SFPDFR:SpawnVehicle(vehKey, label, minRank)
	local rank = self:GetRankInfo()
	if minRank and rank.level < minRank then
		local req = self.Ranks[minRank]
		self:Notify("Requiere rango: " .. (req and req.name or ("Nivel " .. minRank)), "danger")
		return nil
	end
	local arch = (VehicleArchetype and VehicleArchetype[vehKey]) or vehKey
	local x, y, z = FrontPos(6.5)
	if not x then return nil end
	local ok, veh = pcall(SpawnEntityFromArchetype, arch, x, y, z, 0, 0, 0)
	if not ok or not veh or veh == GetInvalidEntityId() then
		self:Notify("Error desplegando: " .. tostring(label or vehKey), "danger")
		return nil
	end
	TrackEnt(veh)
	pcall(SetVehicleLockState, veh, 1)
	pcall(ScriptHook.EnableVehicleEngine, veh, true)
	pcall(ScriptHook.EnableVehicleEmergencyLight, veh, true)
	pcall(ScriptHook.PutPlayerInVehicleDelayed, veh, 200)
	self:Notify("Unidad desplegada: " .. tostring(label or vehKey), "on")
	return veh
end

function SFPDFR:GoOnDuty()
	if self.OnDuty then
		self:Notify("Ya estas de servicio SFPD", "info")
		return
	end
	local plyId = GetPlayer()
	if plyId and type(ScriptHook.GetGraphicKitModelByEntityId) == "function" then
		local ok, m = pcall(ScriptHook.GetGraphicKitModelByEntityId, plyId)
		if ok and type(m) == "string" and tonumber(m) == nil then
			self.SavedPreDutyModel = m
		else
			self.SavedPreDutyModel = "_W2CH_MOD_AVATARPRESETS_DONOTUSE.avatar_Dedsec"
		end
	end
	self.OnDuty = true
	self:ApplyPoliceFactions()
	self:EquipRankLoadout(true)
	local rank = self:GetRankInfo()
	self:SpawnVehicle(rank.vehicleKey, rank.vehicleName, 1)
	self.NextAutoCallTime = os.clock() + 30
	self:Notify(string.format("EN SERVICIO SFPD (%s) | Dispatch activo", rank.name), "on")
end

function SFPDFR:GoOffDuty()
	if not self.OnDuty then
		self:Notify("No estas de servicio", "info")
		return
	end
	self.PendingCall = nil
	self:ClearActiveCall(true)
	self:ClearMarkedTarget(true)
	self.OnDuty = false
	pcall(FelonySystemEnable, true)
	local plyId = GetPlayer()
	if plyId and Affiliation and RelationShips then
		local neutral = RelationShips["NotThreat"] or 1
		for _, affId in pairs(Affiliation) do
			pcall(SetSquadRelationship, affId, neutral, plyId)
		end
	end
	local restore = (type(self.SavedPreDutyModel) == "string" and #self.SavedPreDutyModel > 0 and tonumber(self.SavedPreDutyModel) == nil)
		and self.SavedPreDutyModel or "_W2CH_MOD_AVATARPRESETS_DONOTUSE.avatar_Dedsec"
	pcall(ScriptHook.SetLocalPlayerGraphicKitModel, restore)
	self:Notify("FUERA DE SERVICIO SFPD (Modo Civil)", "off")
end

function SFPDFR:ToggleDuty()
	if self.OnDuty then self:GoOffDuty() else self:GoOnDuty() end
end

local function PickCalloutSpot()
	local plyId = GetPlayer()
	local px, py = 0, 0
	if plyId then
		_, px = pcall(GetEntityPosition, plyId, 0)
		_, py = pcall(GetEntityPosition, plyId, 1)
		px, py = px or 0, py or 0
	end
	local candidates = {}
	local ok, ents = pcall(ScriptHook.GetAllEntities)
	if ok and type(ents) == "table" then
		for _, id in ipairs(ents) do
			local _, ename = pcall(GetEntityName, id)
			if type(ename) == "string" and string.sub(ename, 1, 23) == "MapIcon.AreaOfInterest." then
				local _, x = pcall(GetEntityPosition, id, 0)
				local _, y = pcall(GetEntityPosition, id, 1)
				local _, z = pcall(GetEntityPosition, id, 2)
				if x and y and z then
					local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
					if d >= 160 and d <= 650 then
						table.insert(candidates, { string.sub(ename, 24), x, y, z + 1.5, d })
					end
				end
			end
		end
	end
	if #candidates > 0 then
		local p = candidates[math.random(1, #candidates)]
		return p[1], p[2], p[3], p[4], p[5]
	end
	local fb = FALLBACK_ZONES[math.random(1, #FALLBACK_ZONES)]
	local d = math.sqrt((fb[2] - px) ^ 2 + (fb[3] - py) ^ 2)
	return fb[1], fb[2], fb[3], fb[4], d
end

----------------------------------------------------------------------
-- DISPATCH SYSTEM (Llamada entrante -> [Y] Aceptar / [N] Rechazar)
----------------------------------------------------------------------
function SFPDFR:OfferDispatchCall(typeId)
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero ([E] Comisaria / [F5])", "danger")
		return false
	end
	local def = nil
	if typeId then
		for _, c in ipairs(self.CalloutTypes) do
			if c.id == typeId then def = c; break end
		end
	end
	if not def then def = self.CalloutTypes[math.random(1, #self.CalloutTypes)] end
	local zoneName, tx, ty, tz, dist = PickCalloutSpot()
	self.PendingCall = {
		def = def,
		zone = zoneName,
		x = tx, y = ty, z = tz,
		dist = dist or 300,
		expiresAt = os.clock() + 25.0
	}
	self:Notify(string.format("DISPATCH [%s] %s (%s) - [Y] Acudir | [N] Rechazar", def.code, def.title, zoneName), "info")
	return true
end

function SFPDFR:AcceptPendingOrRequest()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return false
	end
	if self.PendingCall then
		local p = self.PendingCall
		self.PendingCall = nil
		return self:StartCallout(p.def, p.zone, p.x, p.y, p.z)
	end
	return self:OfferDispatchCall(nil)
end

function SFPDFR:DeclineOrCancelCall()
	if self.PendingCall then
		self.PendingCall = nil
		self:Notify("Dispatch rechazado (asignado a otra unidad)", "off")
		self.NextAutoCallTime = os.clock() + math.random(55, 95)
		return
	end
	if self.ActiveCall then
		self:ClearActiveCall(false)
	end
end

function SFPDFR:ClearActiveCall(silent)
	if self.ActiveCall then
		if self.ActiveCall.entity and self.ActiveCall.entity ~= GetInvalidEntityId() then
			pcall(RemoveEntity, self.ActiveCall.entity)
		end
		self.ActiveCall = nil
	end
	if type(ClearGPS3DTarget) == "function" then pcall(ClearGPS3DTarget) end
	if not silent then self:Notify("Aviso cancelado (10-22)", "off") end
end

function SFPDFR:CompleteActiveCall(reason)
	if not self.ActiveCall then return end
	local call = self.ActiveCall
	self.ActiveCall = nil
	if type(ClearGPS3DTarget) == "function" then pcall(ClearGPS3DTarget) end

	local c = self:GetCareer()
	c.calls = (c.calls or 0) + 1
	self:AddCareerXP(call.rewardXP, call.rewardCash, call.rewardRep, reason or ("Codigo 4: " .. call.code))
	self.NextAutoCallTime = os.clock() + math.random(65, 110)
end

function SFPDFR:StartCallout(def, zoneName, tx, ty, tz)
	self:ClearActiveCall(true)
	local vehKey = CRIMINAL_VEHICLES[math.random(1, #CRIMINAL_VEHICLES)]
	local arch = (VehicleArchetype and VehicleArchetype[vehKey]) or vehKey
	local ent = nil
	local ok, spawned = pcall(SpawnEntityFromArchetype, arch, tx, ty, tz + 0.6, 0, 0, 0)
	if ok and spawned and spawned ~= GetInvalidEntityId() then
		ent = spawned
		TrackEnt(ent)
		pcall(ScriptHook.EnableVehicleEngine, ent, true)
		if def.autonomous then pcall(SetIsVehicleAutonomous, ent, 1) end
	end
	if def.id == "ambush" and Globals and Globals.FREEROAM then
		Globals.FREEROAM.TriggerAmbushNow = 1
	end
	if type(SetGPS3DTarget) == "function" then pcall(SetGPS3DTarget, tx, ty, tz) end

	self.ActiveCall = {
		id = def.id, code = def.code, title = def.title, desc = def.desc,
		zone = zoneName, x = tx, y = ty, z = tz, entity = ent,
		arrived = false, dist = 0,
		rewardXP = def.rewardXP, rewardCash = def.rewardCash, rewardRep = def.rewardRep
	}
	self:Notify(string.format("ACUDIENDO [%s] %s en %s (GPS 3D activo)", def.code, def.title, zoneName), "on")
	return true
end

function SFPDFR:TriggerCallout(typeId)
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return false
	end
	local def = nil
	if typeId then
		for _, c in ipairs(self.CalloutTypes) do
			if c.id == typeId then def = c; break end
		end
	end
	if not def then def = self.CalloutTypes[math.random(1, #self.CalloutTypes)] end
	local zoneName, tx, ty, tz = PickCalloutSpot()
	return self:StartCallout(def, zoneName, tx, ty, tz)
end

function SFPDFR:TeleportToActiveCall()
	if not self.ActiveCall then
		self:Notify("No hay aviso activo", "danger")
		return
	end
	local c = self.ActiveCall
	pcall(ScriptHook.Teleport, c.x - 10.0, c.y - 10.0, c.z + 1.0)
	self:Notify("Desplazado a escena " .. c.code, "info")
end

----------------------------------------------------------------------
-- TARGETING & REAL LEGAL / ILLEGAL NPC INTERACTIONS
----------------------------------------------------------------------
local function GetAimedOrNearEntity(preferNpc)
	local plyId = GetPlayer()
	local myVeh = nil
	if plyId then
		local okV, v = pcall(GetCurrentVehicleEntityId, plyId)
		if okV and v and v ~= GetInvalidEntityId() then myVeh = v end
	end
	if type(GetReticleHitEntity) == "function" then
		local ok, ent = pcall(GetReticleHitEntity)
		if ok and IsEntValid(ent) and ent ~= plyId and ent ~= myVeh then return ent end
	end
	if not plyId or type(ScriptHook.GetEntitiesInRange) ~= "function" then return nil end
	local okL, list = pcall(ScriptHook.GetEntitiesInRange, plyId, 16.0)
	if okL and type(list) == "table" then
		local fallback = nil
		for _, id in ipairs(list) do
			if id ~= plyId and id ~= myVeh and IsEntValid(id) then
				local _, ename = pcall(GetEntityName, id)
				if not (type(ename) == "string" and string.sub(ename, 1, 8) == "MapIcon.") then
					local _, cls = pcall(ScriptHook.GetEntityClassName, id)
					local low = string.lower(tostring(cls or ""))
					if preferNpc and (low:find("pawn", 1, true) or low:find("npc", 1, true)) then
						return id
					elseif (not preferNpc) and low:find("veh", 1, true) then
						return id
					end
					if not fallback then fallback = id end
				end
			end
		end
		return fallback
	end
	return nil
end

local function IsEntityCriminal(ent)
	if not IsEntValid(ent) then return false end
	if type(IsPawnEnemy) == "function" then
		local ok, r = pcall(IsPawnEnemy, ent)
		if ok and (r == 1 or r == true) then return true end
	end
	if type(IsPawnInEnemyGroups) == "function" then
		local ok, r = pcall(IsPawnInEnemyGroups, ent)
		if ok and (r == 1 or r == true) then return true end
	end
	if type(GetCivilianThreatState) == "function" then
		local ok, st = pcall(GetCivilianThreatState, ent)
		if ok and tonumber(st) and tonumber(st) > 0 then return true end
	end
	return false
end

function SFPDFR:ClearMarkedTarget(silent)
	if self.MarkedTarget and IsEntValid(self.MarkedTarget) then
		if type(StopEntityHighlight) == "function" then pcall(StopEntityHighlight, self.MarkedTarget) end
	end
	self.MarkedTarget = nil
	self.MarkedState = nil
	self.MarkedLegal = nil
	if not silent then self:Notify("Objetivo policial desmarcado", "off") end
end

-- Senalar / Fijar objetivo en mira (para rendicion o fuego autorizado)
function SFPDFR:MarkTarget()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return nil
	end
	local ent = GetAimedOrNearEntity(true)
	if not ent then
		self:Notify("Apunta a un sospechoso o NPC primero", "danger")
		return nil
	end
	self:ClearMarkedTarget(true)
	self.MarkedTarget = ent
	self.MarkedState = "active"
	self.MarkedLegal = not IsEntityCriminal(ent)

	if type(SetTargetTagEntity) == "function" then pcall(SetTargetTagEntity, ent) end
	local _, x = pcall(GetEntityPosition, ent, 0)
	local _, y = pcall(GetEntityPosition, ent, 1)
	local _, z = pcall(GetEntityPosition, ent, 2)
	if x and y and z and type(SetGPS3DTarget) == "function" then
		pcall(SetGPS3DTarget, x, y, z)
	end

	local statusStr = self.MarkedLegal and "LEGAL (Ciudadano)" or "ILEGAL (Sospechoso/Banda)"
	self:Notify("OBJETIVO SENALADO: " .. statusStr, self.MarkedLegal and "info" or "danger")
	print(string.format("[SFPDFR] Objetivo fijado ID=%s | Estado=%s", tostring(ent), statusStr))
	return ent
end

-- Pedir Documentacion / Escaneo ctOS (Legal vs Ilegal)
function SFPDFR:CheckNPCId()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local ent = (self.MarkedTarget and IsEntValid(self.MarkedTarget)) and self.MarkedTarget or GetAimedOrNearEntity(true)
	if not ent then
		self:Notify("Apunta a un NPC para pedir documentacion", "danger")
		return
	end
	local isCrim = IsEntityCriminal(ent)
	local _, cls = pcall(ScriptHook.GetEntityClassName, ent)
	local _, hash = pcall(ScriptHook.GetArchetypeHashByEntityId, ent)
	local plyId = GetPlayer()
	if plyId and type(StartCivilianLookAt) == "function" then pcall(StartCivilianLookAt, ent, plyId) end

	self.MarkedTarget = ent
	self.MarkedLegal = not isCrim
	self.MarkedState = self.MarkedState or "active"

	if isCrim then
		self:Notify("MDT ctOS: ILEGAL / BUSCADO! Puedes hacerlo rendirse o abatir", "danger")
	else
		self:Notify("MDT ctOS: LEGAL (Sin antecedentes) - Multar o Dejar seguir", "on")
	end
	print(string.format("[SFPDFR MDT] ID=%s | Clase=%s | Hash=%s | %s",
		tostring(ent), tostring(cls), tostring(hash), isCrim and "ILEGAL/HOSTIL" or "LEGAL/CIVIL"))
end

-- Hacer rendirse SIN MORIR (No Letal: desarma, frena huida, inmune a muerte, inmovilizado)
function SFPDFR:OrderSurrender()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local ent = (self.MarkedTarget and IsEntValid(self.MarkedTarget)) and self.MarkedTarget or GetAimedOrNearEntity(true)
	if not ent then
		self:Notify("Senala o apunta a un sospechoso primero", "danger")
		return
	end
	self.MarkedTarget = ent
	self.MarkedState = "surrendered"

	-- Garantizar que NO muere y cesa toda agresion/huida
	pcall(SetPawnImmuneToDeath, ent, 1)
	if type(SetCombatAllowedOverride) == "function" then pcall(SetCombatAllowedOverride, ent, 0) end
	if type(StopFleeBehavior) == "function" then pcall(StopFleeBehavior, ent) end
	if type(StopOnFootFleeBehavior) == "function" then pcall(StopOnFootFleeBehavior, ent) end
	if type(AbortAICmdStandAndShoot) == "function" then pcall(AbortAICmdStandAndShoot, ent) end
	pcall(SetPhysicsEnabled, ent, 0)
	local plyId = GetPlayer()
	if plyId and type(StartCivilianLookAt) == "function" then pcall(StartCivilianLookAt, ent, plyId) end

	self:Notify("SOSPECHOSO RENDIDO (Vivo) - Usa Esposar/Custodia para detenerlo", "on")
end

-- Esposar y trasladar a custodia (recompensa mayor por arresto no letal!)
function SFPDFR:CuffAndTransport()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local ent = (self.MarkedTarget and IsEntValid(self.MarkedTarget)) and self.MarkedTarget or GetAimedOrNearEntity(true)
	if not ent then
		self:Notify("Apunta o senala a un sospechoso primero", "danger")
		return
	end
	local wasSurrendered = (self.MarkedTarget == ent and self.MarkedState == "surrendered")
	pcall(SetPhysicsEnabled, ent, 1)
	if type(GoToUnspawn) == "function" then pcall(GoToUnspawn, ent) end
	pcall(RemoveEntity, ent)

	local c = self:GetCareer()
	c.arrests = (c.arrests or 0) + 1
	self:ClearMarkedTarget(true)

	if self.ActiveCall and self.ActiveCall.entity == ent then
		self:CompleteActiveCall("Detencion sin bajas (Codigo 4)")
		return
	end
	if wasSurrendered then
		self:AddCareerXP(60, 3500, 40, "Custodia no letal completada")
	else
		self:AddCareerXP(40, 2500, 25, "Sospechoso arrestado")
	end
end

-- Ordenar ABATIR al objetivo senalado (Fuego Autorizado a refuerzos/companeros)
function SFPDFR:OrderLethalEngagement()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local ent = (self.MarkedTarget and IsEntValid(self.MarkedTarget)) and self.MarkedTarget or GetAimedOrNearEntity(true)
	if not ent then
		self:Notify("Senala un objetivo primero", "danger")
		return
	end
	self.MarkedTarget = ent
	self.MarkedState = "active"
	pcall(SetPawnImmuneToDeath, ent, 0)
	pcall(SetPhysicsEnabled, ent, 1)
	if type(SetCombatAllowedOverride) == "function" then pcall(SetCombatAllowedOverride, ent, 1) end

	local engaged = 0
	for _, unit in ipairs(self.BackupUnits) do
		if IsEntValid(unit) then
			if type(SendAICmdSetCombatTarget) == "function" then pcall(SendAICmdSetCombatTarget, unit, ent) end
			if type(SendAICommand_ShootAt) == "function" then pcall(SendAICommand_ShootAt, unit, ent) end
			engaged = engaged + 1
		end
	end
	if engaged > 0 then
		self:Notify(string.format("FUEGO AUTORIZADO: %d unidades abatiendo objetivo", engaged), "danger")
	else
		self:Notify("FUEGO AUTORIZADO sobre objetivo senalado (puedes abatirlo)", "danger")
	end
end

-- Acciones con ciudadanos LEGALES: Multar, Dejar Seguir, Evacuar zona
function SFPDFR:IssueTicket()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local c = self:GetCareer()
	c.stops = (c.stops or 0) + 1
	self:AddCareerXP(15, 1200, 10, "Multa de trafico / civica emitida")
	self:ReleaseStoppedVehicle(true)
end

function SFPDFR:ReleaseStoppedVehicle(silent)
	if self.LastStoppedVehicle and IsEntValid(self.LastStoppedVehicle) then
		pcall(ScriptHook.EnableVehicleEngine, self.LastStoppedVehicle, true)
		pcall(SetIsVehicleAutonomous, self.LastStoppedVehicle, 1)
		self.LastStoppedVehicle = nil
		if not silent then
			self:AddCareerXP(10, 500, 10, "Vehiculo liberado tras control")
		end
		return
	end
	if not silent then self:Notify("No hay vehiculo retenido en control 10-11", "info") end
end

function SFPDFR:EvacuateCivilians()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local plyId = GetPlayer()
	if not plyId or type(ScriptHook.GetEntitiesInRange) ~= "function" then return end
	local ok, list = pcall(ScriptHook.GetEntitiesInRange, plyId, 25.0)
	local moved = 0
	if ok and type(list) == "table" then
		for _, id in ipairs(list) do
			if id ~= plyId and IsEntValid(id) and not IsEntityCriminal(id) then
				local _, cls = pcall(ScriptHook.GetEntityClassName, id)
				if type(cls) == "string" and string.find(string.lower(cls), "pawn", 1, true) then
					if type(StartOnFootFleeBehavior) == "function" then
						pcall(StartOnFootFleeBehavior, id)
						moved = moved + 1
					end
				end
			end
		end
	end
	self:Notify(string.format("Perimetro despejado (%d civiles evacuados)", moved), "on")
end

----------------------------------------------------------------------
-- TRAFFIC STOP (10-11), QUICK ACTION [G], BACKUP UNITS & CODE 3
----------------------------------------------------------------------
function SFPDFR:TrafficStop()
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local ent = GetAimedOrNearEntity(false)
	if not ent and self.ActiveCall and self.ActiveCall.entity and (self.ActiveCall.dist or 999) <= 35 then
		ent = self.ActiveCall.entity
	end
	if not ent then
		self:Notify("Apunta a un vehiculo para darle el alto (10-11)", "danger")
		return
	end
	pcall(SetIsVehicleAutonomous, ent, 0)
	pcall(ForceVehicleStop, ent)
	pcall(ScriptHook.EnableVehicleEngine, ent, false)
	pcall(SetVehicleLockState, ent, 1)
	self.LastStoppedVehicle = ent

	local c = self:GetCareer()
	c.stops = (c.stops or 0) + 1
	if self.ActiveCall and self.ActiveCall.entity == ent then
		self:CompleteActiveCall("Vehiculo interceptado (10-11)")
		return
	end
	self:AddCareerXP(25, 1500, 10, "Control 10-11: Vehiculo detenido (Multar o Liberar)")
end

function SFPDFR:ArrestTarget()
	self:CuffAndTransport()
end

function SFPDFR:QuickContextualAction()
	if not self.OnDuty then return end
	local ent = GetAimedOrNearEntity(false)
	if ent and type(ScriptHook.GetEntityClassName) == "function" then
		local ok, cls = pcall(ScriptHook.GetEntityClassName, ent)
		if ok and type(cls) == "string" and string.find(string.lower(cls), "veh", 1, true) then
			self:TrafficStop()
			return
		end
	end
	if self.ActiveCall and self.ActiveCall.entity and (self.ActiveCall.dist or 999) <= 35 then
		self:TrafficStop()
	elseif self.MarkedTarget and IsEntValid(self.MarkedTarget) and self.MarkedState == "surrendered" then
		self:CuffAndTransport()
	else
		self:OrderSurrender()
	end
end

-- Solicitar patrullas y unidades especializadas
function SFPDFR:CallBackupUnit(unitType)
	if not self.OnDuty then
		self:Notify("Entra de servicio SFPD primero", "danger")
		return
	end
	local rank = self:GetRankInfo()
	local kind = string.lower(tostring(unitType or "patrol"))

	if kind == "partner" then
		local npc = GetAimedOrNearEntity(true)
		local plyId = GetPlayer()
		if npc and plyId then
			pcall(ActivateInvincibility, npc)
			pcall(SendAICommand_FollowTarget, npc, plyId)
			table.insert(self.BackupUnits, npc)
			self:Notify("Companero Oficial asignado (te sigue y cubre)", "on")
		else
			self:Notify("Apunta a un policia/NPC cercano para reclutar escolta", "danger")
		end
		return
	end

	local vehKey, label, minRank = "Police.01", "Patrulla SFPD", 1
	if kind == "interceptor" then vehKey, label, minRank = "Police.02", "Interceptor SFPD", 3
	elseif kind == "fbi" then vehKey, label, minRank = "Offroad.05.05_FBI", "Unidad Tactica FBI", 4
	elseif kind == "swat" then vehKey, label, minRank = "Police.SWAT", "Blindado SWAT", 5
	elseif kind == "ems" then vehKey, label, minRank = "Heavy.Ambulance_01", "Ambulancia EMS", 1
	elseif kind == "fire" then vehKey, label, minRank = "Heavy.Firetruck", "Bomberos SFFD", 1
	end

	if rank.level < minRank then
		self:Notify(string.format("%s requiere Rango %d", label, minRank), "danger")
		return
	end

	local x, y, z = FrontPos(9.5)
	if not x then return end
	local arch = (VehicleArchetype and VehicleArchetype[vehKey]) or vehKey
	local ok, veh = pcall(SpawnEntityFromArchetype, arch, x, y, z, 0, 0, 0)
	if ok and veh and veh ~= GetInvalidEntityId() then
		TrackEnt(veh)
		table.insert(self.BackupUnits, veh)
		pcall(ActivateInvincibility, veh)
		pcall(ScriptHook.EnableVehicleEmergencyLight, veh, true)
		pcall(ScriptHook.EnableVehicleSiren, veh, true)
		pcall(SetIsVehicleAutonomous, veh, 1)
		self:Notify("Refuerzo en camino: " .. label .. " (Codigo 3)", "on")
	end
end

function SFPDFR:CallBackup()
	self:CallBackupUnit("patrol")
end

function SFPDFR:RoadblockStopTraffic()
	if not self.OnDuty then self:Notify("Entra de servicio SFPD primero", "danger"); return end
	local rank = self:GetRankInfo()
	if rank.level < 3 then self:Notify("Corte de Trafico requiere Rango 3 (Sargento)", "danger"); return end
	local plyId = GetPlayer()
	if not plyId then return end
	local okC, myVeh = pcall(GetCurrentVehicleEntityId, plyId)
	local stopped = 0
	if type(ScriptHook.GetEntitiesInRange) == "function" then
		local ok, list = pcall(ScriptHook.GetEntitiesInRange, plyId, 40.0)
		if ok and type(list) == "table" then
			for _, id in ipairs(list) do
				if id ~= plyId and (not okC or id ~= myVeh) and IsEntValid(id) then
					local okCls, cls = pcall(ScriptHook.GetEntityClassName, id)
					if okCls and type(cls) == "string" and string.find(string.lower(cls), "veh", 1, true) then
						pcall(SetIsVehicleAutonomous, id, 0)
						pcall(ForceVehicleStop, id)
						stopped = stopped + 1
					end
				end
			end
		end
	end
	self:Notify(string.format("Bloqueo SFPD: %d vehiculos detenidos (40m)", stopped), "on")
end

function SFPDFR:PoliceScanner()
	if not self.OnDuty then self:Notify("Entra de servicio SFPD primero", "danger"); return end
	local rank = self:GetRankInfo()
	if rank.level < 4 then self:Notify("Escaner ctOS requiere Rango 4 (Detective/FBI)", "danger"); return end
	if type(TagAllEnemies) == "function" then
		pcall(TagAllEnemies)
		self:Notify("Escaner ctOS FBI: Sospechosos marcados", "on")
	end
end

function SFPDFR:DeploySWATOperation()
	if not self.OnDuty then self:Notify("Entra de servicio SFPD primero", "danger"); return end
	local rank = self:GetRankInfo()
	if rank.level < 5 then self:Notify("Operativo SWAT requiere Rango 5 (Comandante)", "danger"); return end
	self:CallBackupUnit("swat")
	if type(TagAllEnemies) == "function" then pcall(TagAllEnemies) end
	if type(LooterAddAmmo) == "function" then pcall(LooterAddAmmo) end
	self:Notify("OPERATIVO SWAT TOTAL DESPLEGADO (Codigo 3)", "on")
end

function SFPDFR:ToggleCode3()
	local plyId = GetPlayer()
	if not plyId then return end
	local okV, v = pcall(GetCurrentVehicleEntityId, plyId)
	if not okV or not v or v == GetInvalidEntityId() then
		self:Notify("Sube a tu patrulla primero", "danger")
		return
	end
	local okS, cur = pcall(ScriptHook.IsVehicleSirenEnabled, v)
	local nxt = not (okS and cur == true)
	pcall(ScriptHook.EnableVehicleSiren, v, nxt)
	pcall(ScriptHook.EnableVehicleEmergencyLight, v, nxt)
	pcall(ScriptHook.EnableVehicleSpotLight, v, nxt)
	self:Notify(nxt and "Codigo 3: Sirena y Balizas ON" or "Codigo 3: OFF", nxt and "on" or "off")
end

function SFPDFR:OnUpdate()
	local now = os.clock()
	if (now - self.LastTick) < 0.4 then return end
	self.LastTick = now

	if not self.OnDuty then return end
	local plyId = GetPlayer()
	if not plyId then return end

	if (now - self.LastDutyEnforce) >= 2.0 then
		self.LastDutyEnforce = now
		self:ApplyPoliceFactions()
	end

	-- Expiracion de llamada entrante de Dispatch
	if self.PendingCall and now >= self.PendingCall.expiresAt then
		self.PendingCall = nil
		self:Notify("Llamada de Dispatch expirada (cubierta por otra unidad)", "off")
		self.NextAutoCallTime = now + math.random(55, 95)
	end

	-- Seguimiento de objetivo senalado
	if self.MarkedTarget and not IsEntValid(self.MarkedTarget) then
		if self.MarkedState == "active" then
			self:AddCareerXP(35, 2000, 15, "Objetivo senalado neutralizado")
		end
		self:ClearMarkedTarget(true)
	end

	if self.ActiveCall then
		local c = self.ActiveCall
		local _, px = pcall(GetEntityPosition, plyId, 0)
		local _, py = pcall(GetEntityPosition, plyId, 1)
		px, py = px or 0, py or 0

		if c.entity and c.entity ~= GetInvalidEntityId() then
			if not IsEntValid(c.entity) then
				self:CompleteActiveCall("Objetivo neutralizado (" .. c.code .. ")")
				return
			end
			local okHp, hp = pcall(GetVehicleHealthPercentage, c.entity)
			if okHp and type(hp) == "number" and hp <= 0.05 then
				self:CompleteActiveCall("Vehiculo sospechoso neutralizado")
				return
			end
			local okX, ex = pcall(GetEntityPosition, c.entity, 0)
			local okY, ey = pcall(GetEntityPosition, c.entity, 1)
			local okZ, ez = pcall(GetEntityPosition, c.entity, 2)
			if okX and okY and okZ and ex and ey and ez then
				c.x, c.y, c.z = ex, ey, ez
				if type(SetGPS3DTarget) == "function" then pcall(SetGPS3DTarget, ex, ey, ez) end
			end
			local okCur, curV = pcall(GetCurrentVehicleEntityId, plyId)
			if okCur and curV == c.entity then
				self:CompleteActiveCall("Vehiculo recuperado por SFPD")
				return
			end
		end

		c.dist = math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2)
		if not c.arrived and c.dist <= 35.0 then
			c.arrived = true
			self:Notify(string.format("En escena [%s]: [G] Alto/Rendicion | [F5] Menu", c.code), "info")
		end
	elseif not self.PendingCall then
		local c = self:GetCareer()
		if c.autoDispatch ~= false and self.NextAutoCallTime > 0 and now >= self.NextAutoCallTime then
			self:OfferDispatchCall(nil)
		end
	end
end
