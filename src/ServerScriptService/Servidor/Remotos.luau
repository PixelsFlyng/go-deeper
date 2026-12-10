--!nonstrict
-- Los remotos: se crean aca y cada pedido pasa por Protocolo (forma), un tope por jugador (Limite) y la cercania.
-- Cada manejo va en pcall: un error responde un "no" generico y deja un warn con codigo, sin datos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Protocolo = require("@game/ReplicatedStorage/Compartido/Protocolo")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Mejoras = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Mejoras")
local Criaturas = require("./Mar/Criaturas")
local Jefes = require("./Mar/Jefes")
local Muelle = require("./Mar/Muelle")

local Remotos = {}

local R = Protocolo.REMOTOS
local ERROR = { ok = false, motivo = "Something went wrong." }
local CARGANDO = { ok = false, motivo = "Loading..." }
local LENTO = { ok = false, motivo = "Slow down." }
local NO = { ok = false, motivo = "Not allowed." }
local MAX_MOTIVO = 80
-- El panel de un puesto se cierra a 1,5 x RADIO_PUESTO: hasta ahi (y un poco, por la altura del personaje) se atiende.
local ALCANCE_PUESTO = Mapa.RADIO_PUESTO * 1.5 + 4

local function nuevo(clase, nombre, padre)
	local i = Instance.new(clase)
	i.Name = nombre
	i.Parent = padre
	return i
end

-- Crea ReplicatedStorage.Remotos. Fx no tiene OnServerEvent (lo que un cliente mande ahi no llega a nadie).
-- SimularCompra solo existe en Studio con Config.SIMULADOR_STUDIO.
function Remotos.crear()
	local carpeta = Instance.new("Folder")
	carpeta.Name = R.Carpeta
	local r = {
		carpeta = carpeta,
		Pedir = nuevo("RemoteFunction", R.Pedir, carpeta),
		Accion = nuevo("RemoteEvent", R.Accion, carpeta),
		Sincro = nuevo("RemoteEvent", R.Sincro, carpeta),
		Fx = nuevo("RemoteEvent", R.Fx, carpeta), -- solo servidor -> clientes: nunca se conecta aca
		Suelo = nuevo("RemoteEvent", Muelle.REMOTO, carpeta), -- cliente -> servidor, sin datos (P2)
	}
	if RunService:IsStudio() and Config.SIMULADOR_STUDIO == true then
		r.SimularCompra = nuevo("RemoteFunction", R.SimularCompra, carpeta)
	end
	carpeta.Parent = ReplicatedStorage
	return r
end

local function motivoDe(res)
	if type(res) == "table" and type(res.motivo) == "string" and #res.motivo > 0 then
		return string.sub(res.motivo, 1, MAX_MOTIVO)
	end
	return "Not now."
end

local function cerca(reg, idPuesto)
	local puesto = Mapa.PUESTOS[idPuesto]
	return puesto ~= nil and reg.pos ~= nil and Mapa.distancia(reg.pos, puesto.pos) <= ALCANCE_PUESTO
end

local function lejos(idPuesto)
	local puesto = Mapa.PUESTOS[idPuesto]
	return { ok = false, motivo = "Get closer to the " .. (if puesto then puesto.nombre else "stall") .. "." }
end

local function pedir(J, jugador, accion, ...)
	local reg = J.registro(jugador)
	if reg == nil then
		return CARGANDO
	end
	if reg.pedidos:tomar(os.clock()) < 1 then
		return LENTO
	end
	local valido, args = Protocolo.validarPedido(accion, ...)
	if not valido then
		return NO
	end
	local def = Protocolo.ACCIONES[accion]
	if def.servidor then
		return J.reintentarCarga(jugador)
	end
	if reg.fase ~= "listo" then
		return CARGANDO
	end
	-- Vender y mejorar solo junto al puesto (el servidor sabe donde esta el personaje; el cliente no lo dice).
	if accion == "vender" and not cerca(reg, "mercado") then
		return lejos("mercado")
	elseif accion == "comprarMejora" then
		local mejora = Mejoras.porId[args[1]]
		if mejora == nil then
			return NO
		end
		if not cerca(reg, mejora.puesto) then
			return lejos(mejora.puesto)
		end
	end
	local partida = reg.partida
	local res = partida[def.metodo](partida, table.unpack(args, 1, args.n))
	local ok = type(res) ~= "table" or res.ok ~= false
	return { ok = ok, motivo = if ok then nil else motivoDe(res), parche = J.parche(reg) }
end

local function accionar(J, jugador, tipo, arg)
	local reg = J.registro(jugador)
	if reg == nil or reg.fase ~= "listo" or reg.pos == nil then
		return
	end
	-- Los de mas se descartan (S2).
	if reg.acciones:tomar(os.clock()) < 1 then
		return
	end
	local valido, cual, valor = Protocolo.validarAccion(tipo, arg)
	if not valido then
		return
	end
	local ahora = workspace:GetServerTimeNow()
	if cual == "red" then
		Criaturas.lanzar(reg, valor, ahora)
	elseif cual == "arpon" then
		Jefes.arpon(reg, valor, ahora)
	end
end

local function simular(J, Compras, jugador, ...)
	if not RunService:IsStudio() then
		return false
	end
	local reg = J.registro(jugador)
	if reg == nil or reg.pedidos:tomar(os.clock()) < 1 then
		return false
	end
	if select("#", ...) ~= 2 then
		return false
	end
	local valido, tipo, clave = Protocolo.validarSimulacion(...)
	if not valido then
		return false
	end
	return Compras.simular(jugador, tipo, clave) == true
end

function Remotos.conectar(r, J, Compras)
	r.Pedir.OnServerInvoke = function(jugador, accion, ...)
		local ok, res = pcall(pedir, J, jugador, accion, ...)
		if not ok then
			warn("[GoDeeper] pedido-error")
			return ERROR
		end
		return res
	end
	r.Accion.OnServerEvent:Connect(function(jugador, tipo, arg)
		if not pcall(accionar, J, jugador, tipo, arg) then
			warn("[GoDeeper] accion-error")
		end
	end)
	-- Sin argumentos y O(1): solo suelta al personaje de quien avisa, una vez por aparicion.
	r.Suelo.OnServerEvent:Connect(function(jugador)
		if not pcall(Muelle.avisar, jugador) then
			warn("[GoDeeper] suelo-error")
		end
	end)
	if r.SimularCompra then
		r.SimularCompra.OnServerInvoke = function(jugador, ...)
			local ok, res = pcall(simular, J, Compras, jugador, ...)
			if not ok then
				warn("[GoDeeper] simular-error")
				return false
			end
			return res
		end
	end
end

return Remotos
