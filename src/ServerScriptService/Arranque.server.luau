--!nonstrict
-- Arranque del servidor, en el orden del PLAN: remotos, mundo, luces, criaturas, jefes, guardado, personaje,
-- jugadores, compras y bucle. Si falla una parte del mundo, el guardado y los recibos igual quedan andando.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Remotos = require("./Servidor/Remotos")
local Construir = require("./Servidor/Mar/Construir")
local Recolectables = require("./Servidor/Mar/Recolectables")
local Criaturas = require("./Servidor/Mar/Criaturas")
local Jefes = require("./Servidor/Mar/Jefes")
local Efectos = require("./Servidor/Mar/Efectos")
local Almacen = require("./Servidor/Almacen")
local Buzo = require("./Servidor/Mar/Buzo")
local Vigia = require("./Servidor/Mar/Vigia")
local Jugadores = require("./Servidor/Jugadores")
local Compras = require("./Servidor/Compras")
local Bucle = require("./Servidor/Bucle")

local function paso(codigo, fn, ...)
	local ok, res = pcall(fn, ...)
	if not ok then
		-- Estos pasos corren antes de que entre nadie: el mensaje no trae datos de jugadores.
		warn("[GoDeeper] " .. codigo .. "-error: " .. string.sub(tostring(res), 1, 300))
		return nil
	end
	return res
end

-- El personaje lo carga siempre el servidor (Buzo), en el muelle y cuando la partida ya esta lista.
Players.CharacterAutoLoads = false

if Players.MaxPlayers > Config.MAX_JUGADORES then
	warn(`[GoDeeper] Server Size is {Players.MaxPlayers}: set it to {Config.MAX_JUGADORES} in Game Settings > Places.`)
end

local remotos = Remotos.crear()
local mundo = paso("construir", Construir.construir)
paso("luces", Recolectables.iniciar, mundo)
paso("criaturas", Criaturas.iniciar, mundo)
Efectos.iniciar(remotos.Fx)
-- Fx va solo del servidor a los clientes: lo que mande un cliente se descarta y nunca se reenvía
-- (sin esta conexión, Roblox encola los envíos y llena el Output de advertencias).
remotos.Fx.OnServerEvent:Connect(function() end)
paso("jefes", Jefes.iniciar, mundo, { posSub = Buzo.posDron, fx = Efectos.enviar })
local datos, enMemoria = Almacen.crear()

paso("buzo", Buzo.iniciar, {
	alMorir = function(reg)
		Bucle.alMorir(reg)
	end,
	alTeletransportar = function(reg, pos)
		Vigia.fijar(reg, pos, workspace:GetServerTimeNow())
	end,
})

Jugadores.iniciar({
	datos = datos, memoria = enMemoria, sincro = remotos.Sincro, compras = Compras,
	buzo = Buzo, criaturas = Criaturas, jefes = Jefes,
})
Compras.iniciar(Jugadores)
Remotos.conectar(remotos, Jugadores, Compras)

MarketplaceService.ProcessReceipt = Compras.procesarRecibo
MarketplaceService.PromptGamePassPurchaseFinished:Connect(Compras.paseTerminado)

Players.PlayerAdded:Connect(Jugadores.entrar)
Players.PlayerRemoving:Connect(Jugadores.salir)
for _, jugador in Players:GetPlayers() do
	task.spawn(Jugadores.entrar, jugador)
end

game:BindToClose(Jugadores.cerrar)
Bucle.iniciar(Jugadores, Compras)
