--!nonstrict
-- La fachada de una partida (puro): el unico que cambia el estado guardado. Cada metodo valida lo
-- suyo y, si algo no sirve (id que no existe, cantidad <= 0, decimal, NaN), devuelve { ok = false }
-- sin tocar nada (S1, S10). Publica sucesos { tipo = ... } a quien se suscriba con p:on.
local Estado = require("../Estado")
local Guardado = require("../Guardado")
local Tienda = require("../Tienda")
local Ritmo = require("./Ritmo")
local Equipo = require("./Equipo")
local Mochila = require("./Mochila")
local Consejo = require("./Consejo")
local Mejoras = require("./Datos/Mejoras")
local Jefes = require("./Datos/Jefes")

local Partida = {}
Partida.__index = Partida

local MAX_N = 1e6
local NO = table.freeze({ ok = false })

local function entero(x, min, max)
	return type(x) == "number" and x == x and x % 1 == 0 and x >= min and x <= max
end

local function normalizarPases(pases)
	local r = Estado.pasesVacios()
	if type(pases) == "table" then
		for _, k in Estado.CLAVES_PASE do
			r[k] = pases[k] == true
		end
	end
	return r
end

-- Saca de la mochila lo que no existe en los datos y recorta las mejoras a su maximo.
local function normalizar(estado)
	for clave, n in estado.mochila do
		if Mochila.valor(clave) <= 0 or not entero(n, 1, MAX_N) then
			estado.mochila[clave] = nil
		end
	end
	for id, nivel in estado.mejoras do
		local m = Mejoras.porId[id]
		if m == nil or type(nivel) ~= "number" or nivel ~= nivel or nivel < 1 then
			estado.mejoras[id] = nil
		else
			estado.mejoras[id] = math.min(math.floor(nivel), m.max)
		end
	end
end

-- estado: el de Estado.nuevo o Guardado.deserializar (se usa y se cambia en el lugar). opts = { pases }.
function Partida.nuevo(estado, opts)
	assert(type(estado) == "table" and type(estado.mochila) == "table", "Partida.nuevo: estado invalido")
	normalizar(estado)
	local self = setmetatable({
		_estado = estado,
		_pases = normalizarPases(opts and opts.pases),
		_oyentes = {},
		_equipo = nil,
		_boostsEquipo = "",
	}, Partida)
	return self
end

function Partida:estado()
	return self._estado
end

function Partida:pases()
	return table.clone(self._pases)
end

function Partida:fijarPases(pases, opts)
	local nuevos = normalizarPases(pases)
	local antes = self._pases
	self._pases = nuevos
	self._equipo = nil
	if not (opts and opts.silencioso) then
		for _, k in Estado.CLAVES_PASE do
			if nuevos[k] and not antes[k] then
				self:emitir({ tipo = "pase", clave = k })
			end
		end
	end
end

-- Cacheado hasta que cambian las mejoras o los pases, o un boost se prende o se apaga.
function Partida:equipo()
	local b = self._estado.boosts
	local clave = (if b.oxigeno > 0 then "o" else "") .. (if b.suerte > 0 then "s" else "")
	if self._equipo == nil or clave ~= self._boostsEquipo then
		self._equipo = Equipo.calcular(self._estado.mejoras, self._pases, b)
		self._boostsEquipo = clave
	end
	return self._equipo
end

-- Sucesos ------------------------------------------------------------------------------------------

function Partida:on(tipo, fn)
	assert(type(tipo) == "string" and type(fn) == "function", "Partida:on(tipo, fn)")
	table.insert(self._oyentes, { tipo = tipo, fn = fn })
end

function Partida:emitir(suceso)
	if type(suceso) ~= "table" or type(suceso.tipo) ~= "string" then
		return
	end
	for _, o in table.clone(self._oyentes) do
		if o.tipo == "*" or o.tipo == suceso.tipo then
			o.fn(suceso)
		end
	end
end

-- Mochila ------------------------------------------------------------------------------------------

function Partida:capacidad()
	return self:equipo().capacidad
end

function Partida:ocupado()
	return Mochila.ocupado(self._estado.mochila)
end

function Partida:llena()
	return self:ocupado() >= self:capacidad()
end

local STAT_DE = { luz = "luces", tesoro = "tesoros" }

function Partida:agregar(clave, n)
	if Mochila.valor(clave) <= 0 or not entero(n, 1, MAX_N) then
		return { ok = false, agregados = 0 }
	end
	local e, eq = self._estado, self:equipo()
	local stat = STAT_DE[string.match(clave, "^(%a+)%-") or ""] or "capturas"
	local agregados, monedas = n, 0
	if eq.autoventa then
		monedas = Mochila.precio(clave, n, eq.venta)
		self:_cobrar(monedas)
		self:anotar("vendido", monedas)
	else
		local claves = 0
		for _ in e.mochila do
			claves += 1
		end
		local lugar = eq.capacidad - self:ocupado()
		if lugar <= 0 or (e.mochila[clave] == nil and claves >= Estado.MAX_CLAVES_MOCHILA) then
			self:emitir({ tipo = "mochilaLlena" })
			return { ok = false, agregados = 0 }
		end
		agregados = math.min(n, lugar)
		e.mochila[clave] = (e.mochila[clave] or 0) + agregados
	end
	-- Boost de suerte: cada tesoro paga al instante un extra en monedas (nada al azar).
	if Mochila.esTesoro(clave) and eq.suerteTesoros > 1 then
		local extra = math.floor(Mochila.valor(clave) * agregados * (eq.suerteTesoros - 1))
		self:_cobrar(extra)
		monedas += extra
	end
	self:anotar(stat, agregados)
	self:emitir({ tipo = "agarro", clave = clave, n = agregados, monedas = if monedas > 0 then monedas else nil })
	return { ok = true, agregados = agregados }
end

function Partida:vender()
	local e = self._estado
	if next(e.mochila) == nil then
		return { ok = false, monedas = 0, tesoros = 0 }
	end
	local venta = self:equipo().venta
	local tesoros = 0 -- monedas que dieron los tesoros (claves tesoro-*)
	for clave, n in e.mochila do
		if Mochila.esTesoro(clave) then
			tesoros += Mochila.precio(clave, n, venta)
		end
	end
	local monedas, items = Mochila.vender(e.mochila, venta)
	self:_cobrar(monedas)
	self:anotar("vendido", monedas)
	self:emitir({ tipo = "vendio", monedas = monedas, items = items, tesoros = tesoros })
	return { ok = true, monedas = monedas, tesoros = tesoros }
end

-- Se queda sin aire (o muere bajo el agua). Con `metros`, el suceso lleva el consejo.
function Partida:perderMitad(metros)
	local perdidos = Mochila.perderMitad(self._estado.mochila)
	self:anotar("sinAire", 1)
	self:emitir({ tipo = "sinAire", perdidos = perdidos, consejo = Consejo.sinAire(self._estado, self._pases, metros) })
	return { perdidos = perdidos }
end

-- Mejoras ------------------------------------------------------------------------------------------

function Partida:costoMejora(id)
	if type(id) ~= "string" or Mejoras.porId[id] == nil then
		return nil
	end
	return Mejoras.costo(id, self._estado.mejoras[id] or 0)
end

function Partida:comprarMejora(id)
	if type(id) ~= "string" or Mejoras.porId[id] == nil then
		return { ok = false, motivo = "Not allowed." }
	end
	local e = self._estado
	local costo = self:costoMejora(id)
	if costo == nil then
		return { ok = false, motivo = "Max level" }
	end
	if e.monedas < costo then
		return { ok = false, motivo = "Need " .. (costo - e.monedas) .. " more coins" }
	end
	e.monedas -= costo
	local nivel = (e.mejoras[id] or 0) + 1
	e.mejoras[id] = nivel
	e.guia.hecha = true
	self._equipo = nil
	self:emitir({ tipo = "mejora", id = id, nivel = nivel })
	return { ok = true }
end

-- La mejora mas barata que todavia no esta al maximo: { id, costo, falta } o nil.
function Partida.proximaMejora(estado, _pases)
	if type(estado) ~= "table" or type(estado.mejoras) ~= "table" then
		return nil
	end
	local mejor = nil
	for _, m in Mejoras.LISTA do
		local costo = Mejoras.costo(m.id, estado.mejoras[m.id] or 0)
		if costo and (mejor == nil or costo < mejor.costo) then
			mejor = { id = m.id, costo = costo }
		end
	end
	if mejor then
		mejor.falta = math.max(0, mejor.costo - (estado.monedas or 0))
	end
	return mejor
end

Partida.valor = Mochila.valor

-- Progreso y monedas -------------------------------------------------------------------------------

function Partida:_cobrar(n)
	if n > 0 then
		local e = self._estado
		e.monedas = math.min(Estado.TOPE_MONEDAS, e.monedas + n)
	end
end

function Partida:sumarMonedas(n)
	if type(n) ~= "number" or n ~= n or n <= 0 or n > Estado.TOPE_MONEDAS then
		return NO
	end
	self:_cobrar(math.floor(n))
	return { ok = true }
end

function Partida:anotarProfundidad(metros)
	if type(metros) ~= "number" or metros ~= metros or metros <= 0 then
		return
	end
	local e = self._estado
	local m = math.min(math.floor(metros), MAX_N)
	if m > e.record then
		local paso = Ritmo.RECORD_AVISO
		local avisar = m // paso > e.record // paso
		e.record = m
		if avisar then
			self:emitir({ tipo = "record", metros = m })
		end
	end
end

function Partida:anotar(stat, n)
	local s = self._estado.stats
	if type(stat) ~= "string" or s[stat] == nil or not entero(n, 1, Estado.TOPE_MONEDAS) then
		return NO
	end
	s[stat] = math.min(Estado.TOPE_MONEDAS, s[stat] + n)
	return { ok = true }
end

-- Una sola vez por jefe. botin: monedas (si no viene, el de los datos).
function Partida:vencerJefe(idJefe, botin)
	local def = if type(idJefe) == "string" then Jefes.porId[idJefe] else nil
	local e = self._estado
	if def == nil or e.jefes[idJefe] then
		return NO
	end
	if botin == nil then
		botin = def.botin
	end
	if type(botin) ~= "number" or botin ~= botin or botin < 0 or botin > Estado.TOPE_MONEDAS then
		return NO
	end
	botin = math.floor(botin)
	e.jefes[idJefe] = true
	self:_cobrar(botin)
	self:emitir({ tipo = "jefeVencido", id = idJefe, botin = botin })
	return { ok = true }
end

-- Descuenta los boosts (solo jugando). El equipo se recalcula solo si un boost se apaga.
function Partida:avanzar(dt)
	Tienda.descontar(self._estado, dt)
end

-- Producto de Robux ya cobrado (lo llama Compras): no depende de estar vivo ni peleando (S11).
function Partida:otorgarProducto(clave)
	local r = Tienda.otorgar(self._estado, clave)
	if r.ok then
		self:emitir({ tipo = "boost", clave = clave, seg = self._estado.boosts[Tienda.BOOST_DE[clave]] })
	end
	return r
end

function Partida:saltearGuia()
	self._estado.guia.hecha = true
	return { ok = true }
end

function Partida:fijarAjuste(id, valor)
	local tipo = if type(id) == "string" then Estado.AJUSTES[id] else nil
	if tipo == nil then
		return { ok = false, motivo = "Unknown setting." }
	end
	local bueno = if tipo == "bool" then type(valor) == "boolean" else entero(valor, tipo[1], tipo[2])
	if not bueno then
		return { ok = false, motivo = "Invalid value." }
	end
	self._estado.ajustes[id] = valor
	return { ok = true }
end

function Partida:serializar()
	return Guardado.serializar(self._estado)
end

return table.freeze(Partida)
