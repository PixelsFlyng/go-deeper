--!nonstrict
-- El borde de la red: nombres de los remotos y validacion de todo lo que llega del cliente.
-- El servidor decide; esto solo deja pasar pedidos con la forma correcta. Ningun pedido trae montos ni precios.
local Config = require("./Config")

local Protocolo = {}

Protocolo.REMOTOS = table.freeze({
	Carpeta = "Remotos",
	Pedir = "Pedir", -- RemoteFunction: cliente -> servidor, con respuesta
	Accion = "Accion", -- RemoteEvent: cliente -> servidor, sin respuesta (red y arpon)
	Sincro = "Sincro", -- RemoteEvent: servidor -> cliente
	Fx = "Fx", -- RemoteEvent: servidor -> todos los clientes (arpones y torpedos que se ven); el servidor no lo escucha
	SimularCompra = "SimularCompra", -- solo existe en Studio
})

Protocolo.AVISOS = table.freeze({ "cargando", "carga-fallida", "studio-sin-guardar", "sesion-perdida", "compra-pendiente", "guardado" })
-- Tipos del RemoteEvent Accion, con el rango entero de su unico argumento. Los torpedos no tienen remoto:
-- los dispara el servidor (S12), asi que "torpedo" se rechaza como cualquier otro tipo.
Protocolo.TIPOS_ACCION = table.freeze({ "red", "arpon" })
local RANGO_ACCION = { red = { 1, 1e6 }, arpon = { 1, 50 } }

local function finito(v)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function esId(v)
	return type(v) == "string" and #v >= 1 and #v <= 40 and string.match(v, "^[A-Za-z0-9_%-]+$") ~= nil
end

local function esEntero(v, min, max)
	return finito(v) and v % 1 == 0 and v >= min and v <= max
end

local ID = esId
-- Un ajuste: bool o entero 1..3 (el servidor revisa cual corresponde a cada id).
local function VALOR_AJUSTE(v)
	return type(v) == "boolean" or esEntero(v, 1, 3)
end

-- accion -> { metodo, args = validadores en orden, opcionales = cuantos al final pueden faltar o ser nil }
local function accion(metodo, args, opcionales)
	return table.freeze({ metodo = metodo, args = args, opcionales = opcionales or 0 })
end

local SIN = {}

Protocolo.ACCIONES = table.freeze({
	vender = accion("vender", SIN),
	comprarMejora = accion("comprarMejora", { ID }),
	saltearGuia = accion("saltearGuia", SIN),
	fijarAjuste = accion("fijarAjuste", { ID, VALOR_AJUSTE }),
	-- La atiende el servidor (Jugadores/Almacen), no la partida.
	reintentarCarga = table.freeze({ metodo = "reintentarCarga", args = SIN, opcionales = 0, servidor = true }),
})

-- Devuelve (true, args) con args.n = cantidad, o (false, motivo). Falta un argumento o sobra uno => rechazo.
function Protocolo.validarPedido(nombre, ...)
	if type(nombre) ~= "string" or #nombre > 40 then
		return false, "bad action"
	end
	local def = Protocolo.ACCIONES[nombre]
	if def == nil then
		return false, "bad action"
	end
	local cuantos = select("#", ...)
	local max = #def.args
	if cuantos > max or cuantos < max - def.opcionales then
		return false, "bad arguments"
	end
	local args = { ... }
	for i, valida in ipairs(def.args) do
		if not valida(args[i]) then
			return false, "bad arguments"
		end
	end
	local copia = table.clone(args)
	copia.n = max
	return true, copia
end

-- Un mensaje del RemoteEvent Accion. Devuelve (true, tipo, arg) o (false, motivo).
function Protocolo.validarAccion(tipo, arg)
	local rango = type(tipo) == "string" and RANGO_ACCION[tipo] or nil
	if rango == nil or not esEntero(arg, rango[1], rango[2]) then
		return false, "bad arguments"
	end
	return true, tipo, arg
end

-- Devuelve (true, tipo, clave) o (false, motivo). La clave tiene que estar en Config.
function Protocolo.validarSimulacion(tipo, clave)
	if type(clave) ~= "string" then
		return false, "bad arguments"
	end
	if tipo == "pase" and Config.PASES[clave] ~= nil then
		return true, tipo, clave
	elseif tipo == "producto" and Config.PRODUCTOS[clave] ~= nil then
		return true, tipo, clave
	end
	return false, "bad arguments"
end

return table.freeze(Protocolo)
