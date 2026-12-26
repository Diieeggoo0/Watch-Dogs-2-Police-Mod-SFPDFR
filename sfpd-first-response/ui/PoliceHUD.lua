-- ============================================================================
-- SFPDFR - ui/PoliceHUD.lua (Standalone SFPD UI, Station [E] Prompt & Radio)
-- Single-table architecture (local P = {}) for Disrupt Lua 5.1 upvalue safety
-- ============================================================================
include("Font.lua")

local P = {
	open = false,
	mode = "radio", -- "station" | "radio" | "fleet" | "callouts" | "ranks" | "stations"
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
		bg       = {  9,  14,  24, 242 },
		header   = {  8,  12,  22, 250 },
		card     = { 15,  23,  42, 244 },
		cardBdr  = { 30,  45,  72, 255 },
		sel      = { 20,  44,  86, 255 },
		selBdr   = { 59, 130, 246, 220 },
		blue     = { 59, 130, 246, 255 },
		blueDark = { 16,  34,  68, 255 },
		red      = { 239,  68,  68, 255 },
		on       = { 34, 197,  94, 255 },
		onBg     = { 15,  46,  31, 255 },
		text     = { 243, 244, 246, 255 },
		dim      = { 156, 163, 175, 255 },
		line     = { 30,  41,  59, 255 },
		shadow   = {  0,   0,   0, 130 },
	}
}

function SFPDFR_Notify(msg, kind)
	local txt = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if txt == "" then return end
	table.insert(P.toasts, 1, {
		text = txt,
		kind = kind or "info",
		t0 = os.clock(),
		ttl = 3.0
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

function P.borderRect(x, y, w, h, fill, bdr)
	if fill then P.rect(x, y, w, h, fill) end
	if bdr then
		P.rect(x, y, w, 1, bdr)
		P.rect(x, y + h - 1, w, 1, bdr)
		P.rect(x, y, 1, h, bdr)
		P.rect(x + w - 1, y, 1, h, bdr)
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
			d3d.DrawRect(x1, y1, math.max(1, P.px(pen + g[i] + g[i + 2]) - x1), math.max(1, P.px(y + g[i + 1] + g[i + 3]) - y1))
		end
		pen = pen + g[1]
	end
end

function P.buildItems()
	local items = {}
	local rank, nextRank, xp = SFPDFR:GetRankInfo()
	local career = SFPDFR:GetCareer()

	local function add(label, hint, fn, tag)
		items[#items + 1] = { text = label, hint = hint or "", fn = fn, tag = tag }
	end

	if P.mode == "fleet" then
		P.title = "GARAJE OFICIAL SFPD / FBI / SWAT"
		P.subtitle = "Rango actual: " .. rank.name .. " (Nivel " .. rank.level .. "/5)"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		for _, u in ipairs(SFPDFR.Fleet) do
			local ok = (rank.level >= u.minRank)
			add((ok and "[OK] " or ("[Rango " .. u.minRank .. "] ")) .. u.name,
				ok and "Desplegar unidad ahora" or ("Desbloqueado en Rango " .. u.minRank),
				function() SFPDFR:SpawnVehicle(u.key, u.name, u.minRank) end,
				ok and "LISTO" or "BLOQ")
		end
	elseif P.mode == "callouts" then
		P.title = "CENTRAL DE RADIO SFPD (5 AVISOS)"
		P.subtitle = "Selecciona un aviso Codigo 2 / Codigo 3"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		for _, c in ipairs(SFPDFR.CalloutTypes) do
			add(string.format("[%s] %s", c.code, c.title), c.desc, function()
				if SFPDFR:TriggerCallout(c.id) then P.open = false end
			end, "+" .. c.rewardXP .. " XP")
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
				ok and "ACTIVO" or (r.minXP .. " XP"))
		end
		add("Bono al Merito (+200 XP SFPD)", "Acelera tu ascenso de rango policial", function()
			SFPDFR:AddCareerXP(200, 0, 20, "Medalla al Merito SFPD")
			P.buildItems()
		end, "+200 XP")
	elseif P.mode == "stations" then
		P.title = "COMISARIAS SFPD / OAKLAND PD"
		P.subtitle = "Ve a cualquier comisaria y pulsa [E]"
		add("<< Volver", "Regresar al menu policial", function() P.setMode("radio") end)
		add("Ruta GPS a Comisaria mas Cercana", "Marca la comisaria en el GPS 3D", function()
			SFPDFR_Stations:RouteToNearest()
			P.open = false
		end, "GPS")
		for idx, st in ipairs(SFPDFR_Stations.List) do
			add("Ir a: " .. st.name, st.district, function()
				SFPDFR_Stations:TeleportTo(idx)
				P.open = false
			end, "TP")
		end
	else
		local atStation = (P.mode == "station" and P.nearStation ~= nil)
		P.title = atStation and ("COMISARIA: " .. P.nearStation.name) or "SFPD FIRST RESPONSE (LSPDFR)"
		local nxtStr = nextRank and string.format("%d/%d XP", xp, nextRank.minXP) or (xp .. " XP MAX")
		P.subtitle = string.format("%s | %s | [Y] Aviso [G] Alto/Arresto [K] Codigo 3", rank.name, nxtStr)

		add(SFPDFR.OnDuty and "SALIR DE SERVICIO SFPD (Modo Civil)" or "ENTRAR DE SERVICIO SFPD (Uniforme + Patrulla)",
			"Alterna servicio policial real, armas e inmunidad",
			function() SFPDFR:ToggleDuty(); P.buildItems() end,
			SFPDFR.OnDuty and "ON DUTY" or "OFF")

		add("Pedir Aviso de Radio Ahora [Y]", "Recibe una emergencia policial aleatoria", function()
			if SFPDFR:TriggerCallout(nil) then P.open = false end
		end, "RADIO")

		add("Elegir Tipo de Aviso (5 Callouts) >", "10-80, 10-71, 10-32, 10-54, 10-66", function()
			P.setMode("callouts")
		end, ">")

		if SFPDFR.ActiveCall then
			add("Ir a Escena del Aviso Activo (" .. SFPDFR.ActiveCall.code .. ")", "Teletransporte rapido al aviso", function()
				SFPDFR:TeleportToActiveCall(); P.open = false
			end, "TP")
			add("Cerrar Aviso como Resuelto (Codigo 4)", "Cobra XP SFPD, dinero y reputacion", function()
				SFPDFR:CompleteActiveCall("Codigo 4 confirmado"); P.buildItems()
			end, "FIN")
		end

		add("Dar el Alto / Control Trafico 10-11 [G]", "Frena el coche en mira (+25 XP)", function()
			SFPDFR:TrafficStop()
		end, "10-11")

		add("Arrestar Sospechoso en Mira [G]", "Neutraliza sospechoso (+40 XP +Rep)", function()
			SFPDFR:ArrestTarget()
		end, "ARRESTO")

		add("Codigo 3: Sirena + Balizas + Foco [K]", "Activa luces y sirena policial", function()
			SFPDFR:ToggleCode3()
		end, "COD 3")

		add("Pedir Refuerzos SFPD (Patrulla IA)", "Despliega patrulla aliada invencible (Rango 2+)", function()
			SFPDFR:CallBackup()
		end, rank.level >= 2 and "APOYO" or "RANGO 2")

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
			"Recibe avisos automaticos mientras patrullas",
			function()
				career.autoDispatch = not (career.autoDispatch ~= false)
				SFPDFR_Storage:Save()
				SFPDFR:Notify(career.autoDispatch and "Radio Automatica: ON" or "Radio Automatica: OFF")
				P.buildItems()
			end,
			career.autoDispatch ~= false and "ON" or "OFF")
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

function P.drawMenu()
	local C = P.C
	local body, big = SFPDFont.body, SFPDFont.title
	local w, rowH = 540, 36
	local headerH, footerH = 62, 54
	local visCount = math.min(P.rows, #P.items)
	local h = headerH + visCount * rowH + 16 + footerH
	local x = math.floor((P.vpW / P.k) - w - 42)
	local y = 52

	local pulseRed = ((math.floor(os.clock() * 2.5) % 2) == 0)
	P.rect(x + 6, y + 8, w, h, C.shadow)
	P.borderRect(x, y, w, h, C.bg, C.selBdr)
	P.rect(x, y, math.floor(w / 2), 3, pulseRed and C.red or C.blue)
	P.rect(x + math.floor(w / 2), y, math.ceil(w / 2), 3, pulseRed and C.blue or C.red)

	P.rect(x + 1, y + 3, w - 2, headerH - 3, C.header)
	local cntStr = string.format("%d / %d", P.sel, #P.items)
	local cw = P.width(cntStr, body) + 14
	P.borderRect(x + w - 16 - cw, y + 14, cw, 20, C.blueDark, C.blue)
	P.text(x + w - 16 - cw + 7, y + 24, cntStr, C.blue, body)
	P.text(x + 18, y + 24, P.fit(P.title, w - cw - 44, big), C.text, big)
	P.text(x + 18, y + 46, P.fit(P.subtitle, w - 36, body), C.blue, body)

	local ly = y + headerH + 6
	local hasScroll = (#P.items > P.rows)
	local rowW = hasScroll and (w - 34) or (w - 24)
	for r = 0, visCount - 1 do
		local idx = P.top + r
		local it = P.items[idx]
		if not it then break end
		local ry = ly + r * rowH
		local isSel = (idx == P.sel)
		P.borderRect(x + 12, ry + 2, rowW, rowH - 4, isSel and C.sel or C.card, isSel and C.selBdr or C.cardBdr)
		if isSel then P.rect(x + 12, ry + 2, 3, rowH - 4, C.blue) end

		local right = x + 12 + rowW - 10
		if it.tag and it.tag ~= "" then
			local tw = P.width(it.tag, body) + 14
			local bgCol = (it.tag == "ON DUTY" or it.tag == "ON" or it.tag == "LISTO" or it.tag == "ACTIVO") and C.onBg or C.blueDark
			local fgCol = (it.tag == "ON DUTY" or it.tag == "ON" or it.tag == "LISTO" or it.tag == "ACTIVO") and C.on or C.blue
			P.borderRect(right - tw, ry + 8, tw, 20, bgCol, fgCol)
			P.text(right - tw + 7, ry + 18, it.tag, fgCol, body)
			right = right - tw - 10
		end
		P.text(x + 24, ry + rowH / 2, P.fit(it.text, right - (x + 24), body), isSel and C.text or C.dim, body)
	end

	if hasScroll then
		local listH = visCount * rowH - 4
		local th = math.max(24, listH * P.rows / #P.items)
		local ty = ly + 2 + (listH - th) * (P.top - 1) / math.max(1, #P.items - P.rows)
		P.rect(x + w - 14, ly + 2, 4, listH, C.line)
		P.rect(x + w - 14, ty, 4, th, C.blue)
	end

	local fy = y + h - footerH
	P.rect(x + 1, fy, w - 2, 1, C.line)
	P.rect(x + 1, fy + 1, w - 2, footerH - 2, C.header)
	local cur = P.items[P.sel]
	P.text(x + 16, fy + 18, P.fit(cur and cur.hint or "", w - 32, body), C.text, body)
	P.text(x + 16, fy + 38, "Flechas: Mover | Enter: Activar | Back: Volver | F5: Cerrar | by Syntex Labs", C.dim, body)
end

function P.drawStationPrompt()
	if P.open or not P.nearStation or P.nearDist > SFPDFR_Stations.InteractRadius then return end
	if SFPDFR:GetCareer().showStationHUD == false then return end
	local C = P.C
	local body = SFPDFont.body
	local msg = string.format("[E] %s  -  Abrir Central SFPD (Servicio / Garaje / Armeria)", P.nearStation.name)
	local bw = P.width(msg, body) + 34
	local bh = 36
	local x = math.floor(((P.vpW / P.k) - bw) / 2)
	local y = math.floor((P.vpH / P.k) - 110)

	P.rect(x + 4, y + 4, bw, bh, C.shadow)
	P.borderRect(x, y, bw, bh, C.bg, C.blue)
	P.rect(x, y, 4, bh, C.blue)
	P.text(x + 16, y + bh / 2, msg, C.text, body)
end

function P.drawRadioBanner()
	if P.open or not SFPDFR.OnDuty then return end
	local C = P.C
	local body = SFPDFont.body
	local rank, nextRank, xp = SFPDFR:GetRankInfo()
	local l1, l2, alert
	if SFPDFR.ActiveCall then
		local c = SFPDFR.ActiveCall
		alert = true
		l1 = string.format("RADIO SFPD [%s] %s (%s)", c.code, c.title, c.zone)
		l2 = string.format("Distancia: %.0fm  |  %s  |  [N] Cancelar", c.dist or 0, c.desc)
	else
		alert = false
		local nxt = nextRank and string.format("%d/%d XP", xp, nextRank.minXP) or (xp .. " XP MAX")
		l1 = string.format("SFPD EN SERVICIO  |  %s (%s)", rank.name, nxt)
		l2 = "[F5] Menu SFPD  |  [Y] Pedir Aviso  |  [G] Alto/Arresto  |  [K] Codigo 3"
	end

	local bw = math.max(420, math.min(680, math.max(P.width(l1, body), P.width(l2, body)) + 36))
	local bh = 46
	local x = math.floor(((P.vpW / P.k) - bw) / 2)
	local y = 18
	local pulseRed = alert and ((math.floor(os.clock() * 3) % 2) == 0)
	local barCol = alert and (pulseRed and C.red or C.blue) or C.blue

	P.rect(x + 4, y + 4, bw, bh, C.shadow)
	P.borderRect(x, y, bw, bh, C.bg, barCol)
	P.rect(x, y, bw, 3, barCol)
	P.text(x + 14, y + 16, P.fit(l1, bw - 28, body), alert and C.text or C.blue, body)
	P.text(x + 14, y + 34, P.fit(l2, bw - 28, body), C.dim, body)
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
	local tw, th = 360, 34
	local tx = math.floor((P.vpW / P.k) - tw - 24)
	for i, t in ipairs(P.toasts) do
		local y = 24 + (i - 1) * (th + 8)
		local col = (t.kind == "on") and C.on or ((t.kind == "danger") and C.red or C.blue)
		P.rect(tx + 3, y + 3, tw, th, C.shadow)
		P.borderRect(tx, y, tw, th, C.bg, C.cardBdr)
		P.rect(tx, y, 4, th, col)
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
ScriptHook.RegisterKeyHandler("sfpd_accept", function() if not P.open and SFPDFR.OnDuty then SFPDFR:TriggerCallout(nil) end end)
ScriptHook.RegisterKeyHandler("sfpd_decline", function() if not P.open and SFPDFR.ActiveCall then SFPDFR:ClearActiveCall(false) end end)
ScriptHook.RegisterKeyHandler("sfpd_action", function() if not P.open and SFPDFR.OnDuty then SFPDFR:QuickContextualAction() end end)
ScriptHook.RegisterKeyHandler("sfpd_code3", function() if not P.open and SFPDFR.OnDuty then SFPDFR:ToggleCode3() end end)
ScriptHook.RegisterKeyHandler("sfpd_up", function() P.move(-1) end)
ScriptHook.RegisterKeyHandler("sfpd_down", function() P.move(1) end)
ScriptHook.RegisterKeyHandler("sfpd_select", function() P.select() end)
ScriptHook.RegisterKeyHandler("sfpd_back", function() P.back() end)
