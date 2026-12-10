--!nonstrict
-- Los sucesos del servidor, mostrados cortos: avisos, consejos (4 s), tesoros, la compuerta que se abre
-- y el banner del jefe vencido.
-- Los textos de los consejos vienen del servidor (Consejo) y se muestran tal cual, sin armar nada con ellos.
local Comun = require("./Paneles/Comun")
local Tema = require("./Tema")
local Tienda = require("@game/ReplicatedStorage/Compartido/Tienda")
local Criaturas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Mejoras = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Mejoras")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Partida = require("@game/ReplicatedStorage/Compartido/Buceo/Partida")
local FlechaCompuerta = require("./FlechaCompuerta")

local Sucesos = {}

local DURACION_CONSEJO = 4
local RETRASO_COMPUERTA = 2 -- s: la compuerta se abre a la vista (Ambiente) y despues se avisa por donde bajar

local function entero(x)
	return if type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge then x else nil
end

-- Nombre de un pase o de un producto por su clave (o por el boost que da).
local function nombreDeCompra(clave)
	for _, lista in { Tienda.PASES, Tienda.PRODUCTOS } do
		for _, p in lista do
			if p.clave == clave or Tienda.BOOST_DE[p.clave] == clave then
				return p.nombre
			end
		end
	end
	return nil
end

function Sucesos.nuevo(ctx)
	local avisos = ctx.avisos

	local manejadores = {
		consejo = function(s)
			if type(s.texto) == "string" then
				avisos.toast(s.texto, "aviso", DURACION_CONSEJO)
			end
		end,
		sinAire = function(s)
			avisos.toast("You ran out of air. You lost half of your haul.", "peligro", DURACION_CONSEJO)
			if type(s.consejo) == "string" then
				avisos.toast(s.consejo, "aviso", DURACION_CONSEJO)
			end
		end,
		vendio = function(s)
			local n = entero(s.monedas)
			if n and n > 0 then
				avisos.toast("Sold! +" .. Comun.fmt(n) .. " coins.", "ok")
			end
		end,
		mejora = function(s)
			local def = if type(s.id) == "string" then Mejoras.porId[s.id] else nil
			local nivel = entero(s.nivel)
			if def and nivel then
				avisos.toast(def.nombre .. " · Level " .. nivel, "ok", nil, "mejora")
			end
		end,
		agarro = function(s)
			local cr = if type(s.clave) == "string" then Criaturas.porId[s.clave] else nil
			if cr then
				local r = Tema.rareza[cr.rareza] or Tema.rareza[1]
				avisos.toast("Caught: " .. cr.nombre .. " (" .. r.nombre .. ")", "ok")
			elseif type(s.clave) == "string" and string.sub(s.clave, 1, 7) == "tesoro-" then
				-- "+1 Treasure" con lo que vale (sin pases ni boosts: eso se ve al vender)
				local n = entero(s.n)
				if n and n >= 1 and n <= 1000 then
					local valor = Partida.valor(s.clave) * n
					avisos.toast("+" .. n .. (if n == 1 then " Treasure" else " Treasures") .. " · " .. Comun.fmt(valor) .. " coins", "logro")
					ctx.sonido.reproducir("tesoro")
				end
			end
		end,
		mochilaLlena = function()
			avisos.toast("Backpack full. Sell at the Market.", "aviso")
		end,
		captura = function(s)
			if s.estado == "fallo" then
				avisos.toast("It got away!", "aviso")
			end
		end,
		record = function(s)
			local m = entero(s.metros)
			if m then
				avisos.toast("New record: " .. Comun.fmt(m) .. " m", "logro")
			end
		end,
		jefeVencido = function(s)
			local def = if type(s.id) == "string" then Jefes.porId[s.id] else nil
			local botin = s.botin
			local monedas = if type(botin) == "table" then entero(botin.monedas) else entero(botin)
			avisos.banner((if def then def.nombre else "Guardian") .. " defeated!", if monedas then "+" .. Comun.fmt(monedas) .. " coins" else nil)
		end,
		compuerta = function(s)
			local zona = entero(s.zona)
			if zona == nil or Zonas.LISTA[zona + 1] == nil then
				return -- la ultima zona no tiene nada debajo: sin aviso ni flecha
			end
			task.delay(RETRASO_COMPUERTA, function()
				avisos.banner("Gate open: Zone " .. (zona + 1) .. " below", "▼")
				-- el sonido "compuerta" ya lo pone Compuertas cuando cae la compuerta
				FlechaCompuerta.mostrar(ctx, zona)
			end)
		end,
		boost = function(s)
			local nombre = if type(s.clave) == "string" then nombreDeCompra(s.clave) else nil
			if nombre then
				avisos.toast("Thanks! " .. nombre .. " is yours.", "ok")
			end
		end,
		pase = function(s)
			local nombre = if type(s.clave) == "string" then nombreDeCompra(s.clave) else nil
			if nombre then
				avisos.toast("Thanks! " .. nombre .. " is yours.", "ok")
			end
		end,
		-- golpe, salioAFlote y corregido no llevan texto: se ven en el mundo (corregido, sin texto tecnico).
	}

	ctx.espejo.alSuceso(function(s)
		local f = manejadores[s.tipo]
		if f then
			f(s)
		end
	end)
	return {}
end

return Sucesos
