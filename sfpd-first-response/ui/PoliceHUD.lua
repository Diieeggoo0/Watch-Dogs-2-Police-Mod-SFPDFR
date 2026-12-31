-- ============================================================================
-- SFPDFR - ui/PoliceHUD.lua (v1.1.0 by Syntex Labs)
-- Rounded Obsidian UI, Bold Font, Live Dispatch Queue Banner, Marked Target
-- Pill, Real NPC Interactions (Legal/Illegal) & Multi-Unit Backup Menus.
-- Single-table architecture (local P = {}) for Disrupt Lua 5.1 upvalue safety.
-- ============================================================================
include("Font.lua")

local P = {
	open = false,
	mode = "radio", -- "station" | "radio" | "npc" | "backup" | "fleet" | "callouts" | "ranks" | "stations"
	sel = 1,
	top = 1,
	rows = 9,
	items = {},
	title = "SFPD FIRST RESPONSE",
	subtitle = "Central de Policia de San Francisco",
	k = 1.0,
	vpW = 1920,
	vpH = 1080,
	toasts = {},
	nearStation = nil,
	nearDist = 9999,
	lastScan = 0,
	CHAR = "[%z\1-\127\194-\244][\128-\191]*",
	C = {
		bg       = {  11,  14,  18, 246 },
		header   = {  14,  18,  24, 252 },
		card     = {  19,  25,  34, 244 },
		cardBdr  = {  36,  48,  66, 255 },
		sel      = {  20,  46,  82, 255 },
		selBdr   = {  59, 130, 246, 235 },
		blue     = {  59, 130, 246, 255 },
		blueDark = {  16,  34,  66, 255 },
		emerald  = {   0, 217, 142, 255 },
		emDark   = {  10,  44,  34, 255 },
		amber    = { 245, 158,  11, 255 },
		ambDark  = {  56,  38,  10, 255 },
		red      = { 239,  68,  68, 255 },
		redDark  = {  58,  18,  22, 255 },
		on       = {  34, 197,  94, 255 },
		onBg     = {  15,  46,  31, 255 },
		text     = { 244, 247, 250, 255 },
		dim      = { 164, 174, 188, 255 },
		line     = {  32,  42,  56, 255 },
	}
}

function SFPDFR_Notify(msg, kind)
	local txt = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if txt == "" then return end
	table.insert(P.toasts, 1, {
		text = txt,
		kind = kind or "info",
		t0 = os.clock(),
		ttl = 3.2
	})
	while #P.toasts > 3 do table.remove(P.toasts) end
end

function P.px(v) return math.floor(v * P.k + 0.5) end

function P.rect(x, y, w, h, c)
	if w <= 0 or h <= 0 then return end
	d3d.SetColor(c[1], c[2], c[3], c[4])
	local x1, y1 = P.px(x), P.px(y)
	d3d.DrawRect(x1, y1, math.max(1, P.px(x + w) - x1), math.max(1, P.px(y + h) - y1))
end

function P.roundRect(x, y, w, h, r, fill, bdr)
	r = math.floor(math.min(r or 6, w / 2, h / 2))
	if r <= 1 then
		if fill then P.rect(x, y, w, h, fill) end
		if bdr then
			P.rect(x, y, w, 1, bdr)
			P.rect(x, y + h - 1, w, 1, bdr)
			P.rect(x, y, 1, h, bdr)
			P.rect(x + w - 1, y, 1, h, bdr)
		end
		return
	end
	if fill then
		P.rect(x, y + r, w, h - 2 * r, fill)
		for i = 0, r - 1 do
			local dy = r - i - 0.5
			local dx = math.floor(r - math.sqrt(math.max(0, r * r - dy * dy)) + 0.5)
			P.rect(x + dx, y + i, w - 2 * dx, 1, fill)
			P.rect(x + dx, y + h - 1 - i, w - 2 * dx, 1, fill)
		end
	end
	if bdr then
		P.rect(x, y + r, 1, h - 2 * r, bdr)
		P.rect(x + w - 1, y + r, 1, h - 2 * r, bdr)
		local prevDx = r
		for i = 0, r - 1 do
			local dy = r - i - 0.5
			local dx = math.floor(r - math.sqrt(math.max(0, r * r - dy * dy)) + 0.5)
			if i == 0 then
				P.rect(x + dx, y, w - 2 * dx, 1, bdr)
				P.rect(x + dx, y + h - 1, w - 2 * dx, 1, bdr)
			else
				local span = math.max(1, prevDx - dx)
				P.rect(x + dx, y + i, span, 1, bdr)
				P.rect(x + w - dx - span, y + i, span, 1, bdr)
				P.rect(x + dx, y + h - 1 - i, span, 1, bdr)
				P.rect(x + w - dx - span, y + h - 1 - i, span, 1, bdr)
			end
			prevDx = dx
		end
	end
end

function P.width(s, font)
	font = font or SFPDFont.body
	local w = 0
	for ch in tostring(s or ""):gmatch(P.CHAR) do
		w = w + (font.g[ch] or font.g["?"])[1]
	end
	return w
end

function P.fit(s, maxW, font)
	font = font or SFPDFont.body
	s = tostring(s or "")
	if maxW <= 12 or P.width(s, font) <= maxW then return s end
	local out, w = {}, P.width("...", font)
	for ch in s:gmatch(P.CHAR) do
		w = w + (font.g[ch] or font.g["?"])[1]
		if w > maxW then break end
		out[#out + 1] = ch
	end
	return table.concat(out) .. "..."
end

-- Bold readable vector text (matches DedSec Trainer Pro v7.6+)
function P.text(x, cy, s, c, font)
	if not s or s == "" then return end
	font = font or SFPDFont.body
	local y = cy - font.capTop - font.capH / 2
	d3d.SetColor(c[1], c[2], c[3], c[4])
	local pen = x
	for ch in s:gmatch(P.CHAR) do
		local g = font.g[ch] or font.g["?"]
		for i = 2, #g, 4 do
			local x1, y1 = P.px(pen + g[i]), P.px(y + g[i + 1])
			local rw = math.max(2, P.px(pen + g[i] + g[i + 2]) - x1)
			local rh = math.max(1, P.px(y + g[i + 1] + g[i + 3]) - y1)
			d3d.DrawRect(x1, y1, rw, rh)
		end
		pen = pen + g[1]
	end
end

function P.buildItems()
	local items = {}
	local rank, nextRank, xp = SFPDFR:GetRankInfo()
	local career = SFPDFR:GetCareer()

	local function add(label, hint, fn, tag, tagKind)
		items[#items + 1] = { text = label, hint = hint or "", fn = fn, tag = tag, tagKind = tagKind }
	end

	if P.mode == "npc" then
		P.title = "INTERACCIONES POLICIALES CON NPC"
		local mStr = SFPDFR.MarkedTarget
			and (string.format("Objetivo: %s (%s)", SFPDFR.MarkedLegal and "LEGAL" or "ILEGAL", SFPDFR.MarkedState == "surrendered" and "RENDIDO" or "ACTIVO"))
			or "Apunta a un ciudadano o sospechoso y elige accion"
		P.subtitle = mStr
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)

		add("Pedir Documentacion / Escaneo MDT ctOS", "Comprueba si el NPC es LEGAL o ILEGAL/Buscado", function()
			SFPDFR:CheckNPCId(); P.buildItems()
		end, "MDT")

		add("Senalar / Fijar Objetivo en Mira", "Marca al sospechoso con etiqueta y GPS 3D", function()
			SFPDFR:MarkTarget(); P.buildItems()
		end, "FIJAR", "amber")

		add("Ordenar Rendirse (NO LETAL - Sin Morir)", "Desarma, frena huida e inmoviliza vivo al objetivo", function()
			SFPDFR:OrderSurrender(); P.buildItems()
		end, "VIVO", "on")

		add("Esposar y Trasladar a Custodia (+60 XP)", "Detiene al sospechoso (+60 XP si esta rendido)", function()
			SFPDFR:CuffAndTransport(); P.buildItems()
		end, "+60 XP", "on")

		add("Autorizar Abatir Objetivo (Fuego Letal)", "Ordena a refuerzos/companeros disparar al objetivo", function()
			SFPDFR:OrderLethalEngagement(); P.buildItems()
		end, "LETAL", "danger")

		add("Multar Ciudadano / Infraccion Civica", "Emite sancion (+15 XP) y libera coche retenido", function()
			SFPDFR:IssueTicket(); P.buildItems()
		end, "MULTA")

		add("Liberar Vehiculo Retenido (Fin 10-11)", "Deja circular al vehiculo detenido (+10 XP)", function()
			SFPDFR:ReleaseStoppedVehicle(false); P.buildItems()
		end, "LIBRE")

		add("Evacuar Civiles del Perimetro (25m)", "Despeja ciudadanos inocentes de la zona de peligro", function()
			SFPDFR:EvacuateCivilians()
		end, "EVAC")

		if SFPDFR.MarkedTarget then
			add("Desmarcar Objetivo Actual", "Quita el senalamiento policial del NPC", function()
				SFPDFR:ClearMarkedTarget(false); P.buildItems()
			end, "LIMPIAR")
		end

	elseif P.mode == "backup" then
		P.title = "CENTRAL DE REFUERZOS Y PATRULLAS"
		P.subtitle = "Despliega apoyo policial, companeros y emergencias (Codigo 3)"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)

		add("Solicitar Patrulla SFPD (Codigo 3)", "Coche patrulla IA invencible con sirenas", function()
			SFPDFR:CallBackupUnit("patrol")
		end, "SFPD", "on")

		add("Reclutar Companero Oficial a Pie", "NPC en mira te sigue y dispara al objetivo senalado", function()
			SFPDFR:CallBackupUnit("partner")
		end, "ESCOLTA", "on")

		add("Solicitar Interceptor Alta Velocidad", "Unidad rapida Police.02 (Rango 3+)", function()
			SFPDFR:CallBackupUnit("interceptor")
		end, rank.level >= 3 and "RANGO 3" or "BLOQ", rank.level >= 3 and "on" or "danger")

		add("Solicitar Unidad Tactica FBI", "SUV Tactico FBI blindado (Rango 4+)", function()
			SFPDFR:CallBackupUnit("fbi")
		end, rank.level >= 4 and "FBI" or "BLOQ", rank.level >= 4 and "on" or "danger")

		add("Solicitar Blindado SWAT Pesado", "Furgon SWAT tactico + Codigo 3 (Rango 5)", function()
			SFPDFR:CallBackupUnit("swat")
		end, rank.level >= 5 and "SWAT" or "BLOQ", rank.level >= 5 and "on" or "danger")

		add("Solicitar Ambulancia EMS", "Despliega unidad medica de emergencia", function()
			SFPDFR:CallBackupUnit("ems")
		end, "EMS")

		add("Solicitar Camion de Bomberos SFFD", "Despliega unidad de bomberos en escena", function()
			SFPDFR:CallBackupUnit("fire")
		end, "SFFD")

	elseif P.mode == "fleet" then
		P.title = "GARAJE OFICIAL SFPD / FBI / SWAT"
		P.subtitle = "Rango actual: " .. rank.name .. " (Nivel " .. rank.level .. "/5)"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		for _, u in ipairs(SFPDFR.Fleet) do
			local ok = (rank.level >= u.minRank)
			add((ok and "[OK] " or ("[Rango " .. u.minRank .. "] ")) .. u.name,
				ok and "Desplegar unidad ahora" or ("Desbloqueado en Rango " .. u.minRank),
				function() SFPDFR:SpawnVehicle(u.key, u.name, u.minRank) end,
				ok and "LISTO" or "BLOQ", ok and "on" or "danger")
		end

	elseif P.mode == "callouts" then
		P.title = "CENTRAL DISPATCH SFPD (6 AVISOS)"
		P.subtitle = "Envia un aviso a tu radio o acude inmediatamente"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		for _, c in ipairs(SFPDFR.CalloutTypes) do
			add(string.format("[%s] %s", c.code, c.title), c.desc, function()
				if SFPDFR:TriggerCallout(c.id) then P.open = false end
			end, "+" .. c.rewardXP .. " XP", "on")
		end

	elseif P.mode == "ranks" then
		P.title = "ESCALAFON Y EXPEDIENTE SFPD"
		P.subtitle = string.format("XP: %d | Avisos: %d | Arrestos: %d | Controles: %d", xp, career.calls or 0, career.arrests or 0, career.stops or 0)
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		for _, r in ipairs(SFPDFR.Ranks) do
			local ok = (rank.level >= r.level)
			add((ok and "[OK] " or ("[" .. r.minXP .. " XP] ")) .. r.name,
				"Habilidad: " .. (r.ability or r.vehicleName),
				function()
					if ok then SFPDFR:SpawnVehicle(r.vehicleKey, r.vehicleName, r.level)
					else SFPDFR:Notify("Necesitas " .. r.minXP .. " XP SFPD", "danger") end
				end,
				ok and "ACTIVO" or (r.minXP .. " XP"), ok and "on" or "info")
		end
		add("Bono al Merito (+200 XP SFPD)", "Acelera tu ascenso de rango policial", function()
			SFPDFR:AddCareerXP(200, 0, 20, "Medalla al Merito SFPD")
			P.buildItems()
		end, "+200 XP", "amber")

	elseif P.mode == "stations" then
		P.title = "COMISARIAS SFPD / OAKLAND PD"
		P.subtitle = "Ve a cualquier comisaria y pulsa [E]"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		add("Ruta GPS a Comisaria mas Cercana", "Marca la comisaria en el GPS 3D", function()
			SFPDFR_Stations:RouteToNearest()
			P.open = false
		end, "GPS", "on")
		for idx, st in ipairs(SFPDFR_Stations.List) do
			add("Ir a: " .. st.name, st.district, function()
				SFPDFR_Stations:TeleportTo(idx)
				P.open = false
			end, "TP")
		end

	else
		local atStation = (P.mode == "station" and P.nearStation ~= nil)
		P.title = atStation and ("COMISARIA: " .. P.nearStation.name) or "SFPD FIRST RESPONSE v1.1"
		local nxtStr = nextRank and string.format("%d/%d XP", xp, nextRank.minXP) or (xp .. " XP MAX")
		P.subtitle = string.format("%s | %s | [Y] Dispatch [G] Alto/Rendir [K] Cod 3", rank.name, nxtStr)

		add(SFPDFR.OnDuty and "SALIR DE SERVICIO SFPD (Modo Civil)" or "ENTRAR DE SERVICIO SFPD (Uniforme + Patrulla)",
			"Alterna servicio policial real, armas e inmunidad",
			function() SFPDFR:ToggleDuty(); P.buildItems() end,
			SFPDFR.OnDuty and "ON DUTY" or "OFF", SFPDFR.OnDuty and "on" or "info")

		if SFPDFR.PendingCall then
			add("ACEPTAR DISPATCH ENTRANTE (" .. SFPDFR.PendingCall.def.code .. ") [Y]",
				SFPDFR.PendingCall.def.title .. " en " .. SFPDFR.PendingCall.zone,
				function() SFPDFR:AcceptPendingOrRequest(); P.open = false end,
				"ACUDIR", "amber")
		else
			add("Pedir Aviso al Dispatch [Y]", "Recibe una alerta policial aleatoria para aceptar", function()
				SFPDFR:OfferDispatchCall(nil); P.open = false
			end, "DISPATCH")
		end

		add("Interacciones NPC (Legal / Ilegal / Rendir) >", "MDT ctOS, Senalar objetivo, Rendir vivo, Abatir, Multar", function()
			P.setMode("npc")
		end, "NPC >", "on")

		add("Solicitar Patrullas y Refuerzos (7) >", "SFPD, Companero IA, Interceptor, FBI, SWAT, EMS, SFFD", function()
			P.setMode("backup")
		end, "APOYO >", "on")

		add("Elegir Tipo de Aviso (6 Callouts) >", "10-80, 10-71, 10-32, 10-54, 10-15, 10-66", function()
			P.setMode("callouts")
		end, ">")

		if SFPDFR.ActiveCall then
			add("Ir a Escena del Aviso Activo (" .. SFPDFR.ActiveCall.code .. ")", "Teletransporte rapido al aviso", function()
				SFPDFR:TeleportToActiveCall(); P.open = false
			end, "TP", "amber")
			add("Cerrar Aviso como Resuelto (Codigo 4)", "Cobra XP SFPD, dinero y reputacion", function()
				SFPDFR:CompleteActiveCall("Codigo 4 confirmado"); P.buildItems()
			end, "FIN", "on")
		end

		add("Dar el Alto / Control Trafico 10-11 [G]", "Frena el coche en mira (+25 XP)", function()
			SFPDFR:TrafficStop()
		end, "10-11")

		add("Codigo 3: Sirena + Balizas + Foco [K]", "Activa luces y sirena policial", function()
			SFPDFR:ToggleCode3()
		end, "COD 3")

		add("Bloqueo / Corte de Trafico 40m", "Frena todos los vehiculos cercanos (Rango 3+)", function()
			SFPDFR:RoadblockStopTraffic()
		end, rank.level >= 3 and "CORTE" or "RANGO 3")

		add("Escaner Policial ctOS (Marcar Todos)", "Detecta todos los sospechosos del area (Rango 4+)", function()
			SFPDFR:PoliceScanner()
		end, rank.level >= 4 and "FBI" or "RANGO 4")

		add("Operativo SWAT Total (Blindado + Scan)", "Despliega blindado SWAT + escaneo (Rango 5)", function()
			SFPDFR:DeploySWATOperation()
		end, rank.level >= 5 and "SWAT" or "RANGO 5")

		add("Garaje Oficial SFPD / FBI / SWAT (12) >", "12 vehiculos desbloqueados por rango", function()
			P.setMode("fleet")
		end, ">")

		add("Equipar Uniforme y Armas de Mi Rango", "Reequipa Taser, armas y uniforme", function()
			SFPDFR:EquipRankLoadout(false)
		end, "EQUIPO")

		add("Mi Rango y Escalafon SFPD (5 Rangos) >", "Ver XP, avisos, arrestos y ascensos", function()
			P.setMode("ranks")
		end, ">")

		add("Comisarias SFPD / Ruta GPS (4) >", "Ir o marcar comisaria en el mapa", function()
			P.setMode("stations")
		end, ">")

		add("Radio Automatica: " .. (career.autoDispatch ~= false and "ON" or "OFF"),
			"Recibe avisos automaticos del Dispatch mientras patrullas",
			function()
				career.autoDispatch = not (career.autoDispatch ~= false)
				SFPDFR_Storage:Save()
				SFPDFR:Notify(career.autoDispatch and "Radio Automatica: ON" or "Radio Automatica: OFF")
				P.buildItems()
			end,
			career.autoDispatch ~= false and "ON" or "OFF", career.autoDispatch ~= false and "on" or "info")
	end

	P.items = items
	if P.sel > #P.items then P.sel = math.max(1, #P.items) end
	if P.sel < 1 then P.sel = 1 end
end

function P.setMode(m)
	P.mode = m
	P.sel, P.top = 1, 1
	P.buildItems()
end

function SFPDFR_ToggleMenu(mode)
	if P.open then
		P.open = false
	else
		P.open = true
		P.setMode(mode or "radio")
	end
end

function SFPDFR_OnInteractKey()
	if P.open then return end
	if P.nearStation and P.nearDist <= SFPDFR_Stations.InteractRadius then
		P.open = true
		P.setMode("station")
	end
end

function P.move(delta)
	if not P.open or #P.items == 0 then return end
	P.sel = ((P.sel - 1 + delta) % #P.items) + 1
	if P.sel < P.top then P.top = P.sel end
	if P.sel >= P.top + P.rows then P.top = P.sel - P.rows + 1 end
end

function P.select()
	if not P.open then return end
	local it = P.items[P.sel]
	if it and type(it.fn) == "function" then
		local ok, err = pcall(it.fn)
		if not ok then print("[SFPDFR UI] " .. tostring(err)) end
	end
end

function P.back()
	if not P.open then return end
	if P.mode ~= "radio" and P.mode ~= "station" then
		P.setMode("radio")
	else
		P.open = false
	end
end

function P.tagColors(it)
	local C = P.C
	local k = it.tagKind
	if k == "on" or it.tag == "ON DUTY" or it.tag == "ON" or it.tag == "LISTO" or it.tag == "ACTIVO" then
		return C.emDark, C.emerald
	elseif k == "danger" or it.tag == "BLOQ" or it.tag == "LETAL" then
		return C.redDark, C.red
	elseif k == "amber" then
		return C.ambDark, C.amber
	end
	return C.blueDark, C.blue
end

function P.drawMenu()
	local C = P.C
	local body, big = SFPDFont.body, SFPDFont.title
	local w, rowH = 560, 36
	local headerH, footerH = 64, 54
	local visCount = math.min(P.rows, #P.items)
	local h = headerH + visCount * rowH + 16 + footerH
	local x = math.floor((P.vpW / P.k) - w - 42)
	local y = 52

	local pulseRed = ((math.floor(os.clock() * 2.5) % 2) == 0)
	P.roundRect(x, y, w, h, 10, C.bg, C.selBdr)
	P.rect(x + 12, y, math.floor((w - 24) / 2), 3, pulseRed and C.red or C.blue)
	P.rect(x + 12 + math.floor((w - 24) / 2), y, math.ceil((w - 24) / 2), 3, pulseRed and C.blue or C.red)

	local cntStr = string.format("%d / %d", P.sel, #P.items)
	local cw = P.width(cntStr, body) + 14
	P.roundRect(x + w - 16 - cw, y + 14, cw, 22, 5, C.emDark, C.emerald)
	P.text(x + w - 16 - cw + 7, y + 25, cntStr, C.emerald, body)
	P.text(x + 18, y + 24, P.fit(P.title, w - cw - 44, big), C.text, big)
	P.text(x + 18, y + 46, P.fit(P.subtitle, w - 36, body), C.blue, body)
	P.rect(x + 12, y + headerH - 1, w - 24, 1, C.line)

	local ly = y + headerH + 6
	local hasScroll = (#P.items > P.rows)
	local rowW = hasScroll and (w - 34) or (w - 24)
	for r = 0, visCount - 1 do
		local idx = P.top + r
		local it = P.items[idx]
		if not it then break end
		local ry = ly + r * rowH
		local isSel = (idx == P.sel)
		P.roundRect(x + 12, ry + 2, rowW, rowH - 4, 6, isSel and C.sel or C.card, isSel and C.selBdr or C.cardBdr)
		if isSel then P.rect(x + 12, ry + 6, 3, rowH - 12, C.emerald) end

		local right = x + 12 + rowW - 10
		if it.tag and it.tag ~= "" then
			local tw = P.width(it.tag, body) + 14
			local bgCol, fgCol = P.tagColors(it)
			P.roundRect(right - tw, ry + 8, tw, 20, 5, bgCol, fgCol)
			P.text(right - tw + 7, ry + 18, it.tag, fgCol, body)
			right = right - tw - 10
		end
		P.text(x + 24, ry + rowH / 2, P.fit(it.text, right - (x + 24), body), isSel and C.text or C.dim, body)
	end

	if hasScroll then
		local listH = visCount * rowH - 4
		local th = math.max(24, listH * P.rows / #P.items)
		local ty = ly + 2 + (listH - th) * (P.top - 1) / math.max(1, #P.items - P.rows)
		P.roundRect(x + w - 14, ly + 2, 4, listH, 2, C.line, nil)
		P.roundRect(x + w - 14, ty, 4, th, 2, C.emerald, nil)
	end

	local fy = y + h - footerH
	P.rect(x + 12, fy, w - 24, 1, C.line)
	local cur = P.items[P.sel]
	P.text(x + 16, fy + 18, P.fit(cur and cur.hint or "", w - 32, body), C.text, body)
	P.text(x + 16, fy + 38, "Flechas: Mover | Enter: Activar | Back: Volver | F5: Cerrar | by Syntex Labs", C.emerald, body)
end

function P.drawStationPrompt()
	if P.open or not P.nearStation or P.nearDist > SFPDFR_Stations.InteractRadius then return end
	if SFPDFR:GetCareer().showStationHUD == false then return end
	local C = P.C
	local body = SFPDFont.body
	local msg = string.format("[E] %s  -  Abrir Central SFPD (Servicio / Garaje / Armeria)", P.nearStation.name)
	local bw = P.width(msg, body) + 34
	local bh = 38
	local x = math.floor(((P.vpW / P.k) - bw) / 2)
	local y = math.floor((P.vpH / P.k) - 110)

	P.roundRect(x, y, bw, bh, 8, C.bg, C.emerald)
	P.rect(x, y + 6, 4, bh - 12, C.emerald)
	P.text(x + 16, y + bh / 2, msg, C.text, body)
end

function P.drawRadioBanner()
	if P.open or not SFPDFR.OnDuty then return end
	local C = P.C
	local body = SFPDFont.body
	local rank, nextRank, xp = SFPDFR:GetRankInfo()
	local l1, l2, barCol, l1Col

	if SFPDFR.PendingCall then
		local pc = SFPDFR.PendingCall
		local rem = math.max(0, math.ceil(pc.expiresAt - os.clock()))
		local pulse = ((math.floor(os.clock() * 4) % 2) == 0)
		barCol = pulse and C.amber or C.red
		l1Col = C.amber
		l1 = string.format("DISPATCH ENTRANTE [%s] %s (%s - %ds)", pc.def.code, pc.def.title, pc.zone, rem)
		l2 = string.format("Pulsa [Y] ACUDIR al aviso  |  [N] Rechazar  |  Distancia: %.0fm", pc.dist or 0)
	elseif SFPDFR.ActiveCall then
		local c = SFPDFR.ActiveCall
		local pulse = ((math.floor(os.clock() * 3) % 2) == 0)
		barCol = pulse and C.red or C.blue
		l1Col = C.text
		l1 = string.format("RADIO SFPD [%s] %s (%s)", c.code, c.title, c.zone)
		l2 = string.format("Distancia: %.0fm  |  %s  |  [N] Cancelar", c.dist or 0, c.desc)
	else
		barCol = C.blue
		l1Col = C.blue
		local nxt = nextRank and string.format("%d/%d XP", xp, nextRank.minXP) or (xp .. " XP MAX")
		l1 = string.format("SFPD EN SERVICIO  |  %s (%s)", rank.name, nxt)
		l2 = "[F5] Menu SFPD  |  [Y] Dispatch  |  [G] Alto/Rendir  |  [K] Codigo 3"
	end

	local bw = math.max(460, math.min(720, math.max(P.width(l1, body), P.width(l2, body)) + 36))
	local bh = 48
	local x = math.floor(((P.vpW / P.k) - bw) / 2)
	local y = 16

	P.roundRect(x, y, bw, bh, 8, C.bg, barCol)
	P.rect(x + 10, y, bw - 20, 3, barCol)
	P.text(x + 14, y + 17, P.fit(l1, bw - 28, body), l1Col, body)
	P.text(x + 14, y + 35, P.fit(l2, bw - 28, body), C.dim, body)

	-- Pill de Objetivo Senalado debajo del banner
	if SFPDFR.MarkedTarget then
		local legStr = SFPDFR.MarkedLegal and "LEGAL (Ciudadano)" or "ILEGAL (Sospechoso)"
		local stStr = (SFPDFR.MarkedState == "surrendered") and "RENDIDO (Vivo - [G] Esposar)" or "ACTIVO ([G] Rendir | [F5] Abatir)"
		local pillTxt = string.format("OBJETIVO SENALADO: %s  |  %s", legStr, stStr)
		local pw = math.min(700, P.width(pillTxt, body) + 28)
		local px = math.floor(((P.vpW / P.k) - pw) / 2)
		local py = y + bh + 6
		local pCol = (SFPDFR.MarkedState == "surrendered") and C.emerald or (SFPDFR.MarkedLegal and C.blue or C.red)
		P.roundRect(px, py, pw, 26, 6, C.bg, pCol)
		P.text(px + 14, py + 13, P.fit(pillTxt, pw - 28, body), pCol, body)
	end
end

function P.drawToasts()
	if #P.toasts == 0 then return end
	local now = os.clock()
	for i = #P.toasts, 1, -1 do
		if now - P.toasts[i].t0 >= P.toasts[i].ttl then table.remove(P.toasts, i) end
	end
	if #P.toasts == 0 then return end
	local C = P.C
	local body = SFPDFont.body
	local tw, th = 390, 34
	local tx = math.floor((P.vpW / P.k) - tw - 24)
	for i, t in ipairs(P.toasts) do
		local y = 24 + (i - 1) * (th + 8)
		local col = (t.kind == "on") and C.emerald or ((t.kind == "danger") and C.red or C.blue)
		P.roundRect(tx, y, tw, th, 7, C.bg, C.cardBdr)
		P.rect(tx, y + 6, 4, th - 12, col)
		P.text(tx + 14, y + th / 2, P.fit(t.text, tw - 24, body), C.text, body)
	end
end

function SFPDFR_OnRender()
	local now = os.clock()
	if (now - P.lastScan) >= 0.4 then
		P.lastScan = now
		P.nearStation, P.nearDist = SFPDFR_Stations:GetNearest()
	end
	local hasPrompt = (not P.open) and P.nearStation and P.nearDist <= SFPDFR_Stations.InteractRadius
	if not P.open and not SFPDFR.OnDuty and #P.toasts == 0 and not hasPrompt then return end

	local w, h = d3d.GetViewportSize()
	P.vpW = tonumber(w) or 1920
	P.vpH = tonumber(h) or 1080
	P.k = math.max(0.6, P.vpH / 1080)

	if P.open then
		pcall(P.drawMenu)
	else
		if SFPDFR.OnDuty then pcall(P.drawRadioBanner) end
		if hasPrompt then pcall(P.drawStationPrompt) end
	end
	if #P.toasts > 0 then pcall(P.drawToasts) end
end

ScriptHook.RegisterKeyHandler("sfpd_menu", function() SFPDFR_ToggleMenu("radio") end)
ScriptHook.RegisterKeyHandler("sfpd_interact", function() SFPDFR_OnInteractKey() end)
ScriptHook.RegisterKeyHandler("sfpd_accept", function() if not P.open and SFPDFR.OnDuty then SFPDFR:AcceptPendingOrRequest() end end)
ScriptHook.RegisterKeyHandler("sfpd_decline", function() if not P.open and SFPDFR.OnDuty then SFPDFR:DeclineOrCancelCall() end end)
ScriptHook.RegisterKeyHandler("sfpd_action", function() if not P.open and SFPDFR.OnDuty then SFPDFR:QuickContextualAction() end end)
ScriptHook.RegisterKeyHandler("sfpd_code3", function() if not P.open and SFPDFR.OnDuty then SFPDFR:ToggleCode3() end end)
ScriptHook.RegisterKeyHandler("sfpd_up", function() P.move(-1) end)
ScriptHook.RegisterKeyHandler("sfpd_down", function() P.move(1) end)
ScriptHook.RegisterKeyHandler("sfpd_select", function() P.select() end)
ScriptHook.RegisterKeyHandler("sfpd_back", function() P.back() end)
