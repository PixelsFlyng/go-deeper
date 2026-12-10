--!nonstrict
-- Compras con Robux. Productos: solo por ProcessReceipt (idempotente por PurchaseId, ver Puro/Cobro).
-- Pases: solo UserOwnsGamePassAsync y PromptGamePassPurchaseFinished del servidor; viven en memoria,
-- nunca en la partida, en atributos ni en nada que el cliente pueda tocar. El servidor nunca abre un aviso de compra.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Estado = require("@game/ReplicatedStorage/Compartido/Estado")
local Cobro = require("./Puro/Cobro")
local Almacen = require("./Almacen")

local Compras = {}

local INTENTOS_PASE = 3
local REINTENTO_PASES_SEG = 60

local J = nil -- Jugadores (se inyecta: Jugadores tambien usa Compras)

function Compras.iniciar(jugadores)
	J = jugadores
end

-- Consulta cada pase con id > 0. Lo que ya estaba activo (comprado en esta sesion) no se pierde.
-- Devuelve (pases, completos): completos = false si alguna consulta fallo (cuenta como no comprado).
function Compras.verificarPases(jugador, previos)
	local pases = Estado.pasesVacios()
	local completos = true
	for _, clave in Estado.CLAVES_PASE do
		local id = Config.PASES[clave] and Config.PASES[clave].id or 0
		local tiene = previos ~= nil and previos[clave] == true
		if not tiene and type(id) == "number" and id > 0 then
			local ok, r = false, nil
			for intento = 1, INTENTOS_PASE do
				ok, r = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, jugador.UserId, id)
				if ok then
					break
				end
				if intento < INTENTOS_PASE then
					task.wait(intento)
				end
			end
			if ok then
				tiene = r == true
			else
				completos = false
			end
		end
		pases[clave] = tiene
	end
	return pases, completos
end

-- Si al entrar fallo alguna consulta, se reintenta cada 60 s (lo llama el bucle una vez por segundo).
function Compras.reintentarPases(reg, ahora)
	if not reg.pasesIncompletos or reg.revisandoPases or ahora < (reg.proximoPases or 0) then
		return
	end
	reg.revisandoPases = true
	reg.proximoPases = ahora + REINTENTO_PASES_SEG
	task.spawn(function()
		local ok, pases, completos = pcall(Compras.verificarPases, reg.jugador, reg.pases)
		reg.revisandoPases = false
		if not ok or reg.fase ~= "listo" then
			return
		end
		reg.pasesIncompletos = not completos
		for _, clave in Estado.CLAVES_PASE do
			if pases[clave] ~= reg.pases[clave] then
				J.fijarPases(reg, pases, { silencioso = true })
				return
			end
		end
	end)
end

local function activarPase(jugador, clave)
	local reg = J.registro(jugador)
	if reg == nil or reg.pases[clave] == true then
		return
	end
	local pases = table.clone(reg.pases)
	pases[clave] = true
	if reg.fase == "listo" then
		J.fijarPases(reg, pases)
	else
		reg.pases = pases -- se suma a lo que verifique la carga
	end
end

-- PromptGamePassPurchaseFinished (del servidor): con wasPurchased, el pase queda activo al instante.
function Compras.paseTerminado(jugador, paseId, comprado)
	if comprado ~= true then
		return
	end
	local clave = Cobro.clavePase(paseId)
	if clave then
		activarPase(jugador, clave)
	end
end

local function cobrar(jugador, recibo, clave)
	local reg = jugador and J.registro(jugador)
	local cargado = reg ~= nil and reg.fase == "listo"
	local decision, motivo = Cobro.procesar({
		cargado = cargado,
		estado = cargado and reg.partida:estado() or nil,
		recibo = recibo,
		clave = clave,
		otorgar = function(k)
			-- No depende de estar vivo ni peleando (S11): solo suma el tiempo del boost.
			return reg.partida:otorgarProducto(k)
		end,
		guardar = function()
			return J.guardar(reg, false)
		end,
	})
	if motivo == "sin-guardar" or motivo == "fallo" then
		warn("[GoDeeper] compra-" .. motivo)
		J.avisar(reg, "compra-pendiente")
	elseif motivo == "invalido" then
		warn("[GoDeeper] recibo-invalido")
	end
	return decision
end

-- MarketplaceService.ProcessReceipt. Ante cualquier duda, NotProcessedYet: Roblox reintenta.
function Compras.procesarRecibo(recibo)
	local ok, decision = pcall(function()
		if type(recibo) ~= "table" or type(recibo.PlayerId) ~= "number" then
			return Cobro.PENDIENTE
		end
		local jugador = Players:GetPlayerByUserId(recibo.PlayerId)
		if jugador == nil then
			return Cobro.PENDIENTE
		end
		return cobrar(jugador, recibo, Cobro.claveProducto(recibo.ProductId))
	end)
	if not ok then
		warn("[GoDeeper] recibo-error")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if decision == Cobro.OTORGADO then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- SimularCompra (solo Studio): producto -> un recibo falso por el mismo camino del cobro;
-- pase -> activo solo en esta sesion. tipo y clave ya vienen validados por Protocolo.
function Compras.simular(jugador, tipo, clave)
	if not RunService:IsStudio() then
		return false
	end
	local reg = J.registro(jugador)
	if reg == nil or reg.fase ~= "listo" then
		return false
	end
	if tipo == "pase" then
		activarPase(jugador, clave)
		return true
	end
	local recibo = { PurchaseId = Almacen.idAleatorio("studio-"), PlayerId = jugador.UserId, ProductId = 0 }
	return cobrar(jugador, recibo, clave) == Cobro.OTORGADO
end

return Compras
