-- ============================================================================
-- SFPDFR - Watch Dogs 2 Police Mod (LSPDFR for Watch Dogs 2) v1.1.0
-- Standalone ScriptHook Mod | Author: Syntex Labs (Diieeggoo0)
-- Controls: [E] Station | [F5] Menu | [Y] Dispatch | [N] Decline | [G] Stop/Surrender | [K] Code 3
-- ============================================================================

include("core/Storage.lua")
include("core/Stations.lua")
include("core/SFPDCore.lua")
include("ui/PoliceHUD.lua")

local script = Script()

function script:OnLoad()
	print("SFPDFR - Watch Dogs 2 Police Mod v1.1.0 by Syntex Labs cargado! ([F5] Menu SFPD | [E] Comisaria)")
end

function script:OnUpdate()
	SFPDFR:OnUpdate()
end

function script:OnRender()
	SFPDFR_OnRender()
end

function script:OnUnload()
	SFPDFR:ClearActiveCall(true)
	SFPDFR:CleanupEntities()
end

-- Consola F1 dedicada
if ScriptHook and ScriptHook.RegisterCommand then
	ScriptHook.RegisterCommand("sfpd", function() SFPDFR_ToggleMenu("radio") end, {}, "Abre el menu policial SFPDFR (F5)")
	ScriptHook.RegisterCommand("duty", function() SFPDFR:ToggleDuty() end, {}, "Entra o sale de servicio SFPD")
	ScriptHook.RegisterCommand("dispatch", function(kind) SFPDFR:OfferDispatchCall((kind and #kind > 0) and kind or nil) end, {}, "Envia una alerta entrante al Dispatch ([Y] Acudir / [N] Rechazar)")
	ScriptHook.RegisterCommand("call", function(kind) SFPDFR:TriggerCallout((kind and #kind > 0) and kind or nil) end, {}, "Lanza un aviso policial SFPD inmediatamente")
	ScriptHook.RegisterCommand("stop", function() SFPDFR:TrafficStop() end, {}, "Da el alto (10-11) al vehiculo en mira")
	ScriptHook.RegisterCommand("mark", function() SFPDFR:MarkTarget() end, {}, "Senala y fija el objetivo NPC en mira")
	ScriptHook.RegisterCommand("idcheck", function() SFPDFR:CheckNPCId() end, {}, "Escaneo MDT ctOS: comprueba si NPC es legal o ilegal")
	ScriptHook.RegisterCommand("surrender", function() SFPDFR:OrderSurrender() end, {}, "Ordena rendirse al sospechoso sin morir (no letal)")
	ScriptHook.RegisterCommand("cuff", function() SFPDFR:CuffAndTransport() end, {}, "Esposa y traslada a custodia al sospechoso (+60 XP si rendido)")
	ScriptHook.RegisterCommand("arrest", function() SFPDFR:ArrestTarget() end, {}, "Arresta al sospechoso en mira")
	ScriptHook.RegisterCommand("engage", function() SFPDFR:OrderLethalEngagement() end, {}, "Autoriza fuego letal de refuerzos sobre objetivo senalado")
	ScriptHook.RegisterCommand("ticket", function() SFPDFR:IssueTicket() end, {}, "Emite multa civica/trafico y libera coche")
	ScriptHook.RegisterCommand("release", function() SFPDFR:ReleaseStoppedVehicle(false) end, {}, "Libera el vehiculo retenido en control 10-11")
	ScriptHook.RegisterCommand("evac", function() SFPDFR:EvacuateCivilians() end, {}, "Evacua civiles inocentes en 25m")
	ScriptHook.RegisterCommand("backup", function(unit) SFPDFR:CallBackupUnit((unit and #unit > 0) and unit or "patrol") end, {}, "Pide refuerzos: patrol, partner, interceptor, fbi, swat, ems, fire")
	ScriptHook.RegisterCommand("partner", function() SFPDFR:CallBackupUnit("partner") end, {}, "Recluta al oficial/NPC en mira como companero escolta")
	ScriptHook.RegisterCommand("code3", function() SFPDFR:ToggleCode3() end, {}, "Activa o apaga sirena y balizas")
	ScriptHook.RegisterCommand("station", function() SFPDFR_Stations:RouteToNearest() end, {}, "Marca ruta GPS 3D a la comisaria mas cercana")
	ScriptHook.RegisterCommand("roadblock", function() SFPDFR:RoadblockStopTraffic() end, {}, "Bloqueo policial: frena trafico en 40m (Rango 3+)")
	ScriptHook.RegisterCommand("scan", function() SFPDFR:PoliceScanner() end, {}, "Escaner policial ctOS: marca sospechosos (Rango 4+)")
	ScriptHook.RegisterCommand("swat", function() SFPDFR:DeploySWATOperation() end, {}, "Operativo SWAT total: blindado + escaneo (Rango 5)")
end
