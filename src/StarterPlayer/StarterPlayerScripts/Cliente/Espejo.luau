--!nonstrict
-- El espejo de la partida en el cliente: recibe Sincro, valida el plano con Guardado.deserializar y el `vivo`
-- por forma, y lo expone de SOLO LECTURA. Si algo no valida, se queda con lo ultimo bueno.
local Guardado = require("@game/ReplicatedStorage/Compartido/Guardado")
local Sincro = require("@game/ReplicatedStorage/Compartido/Sincro")
local Estado = require("@game/ReplicatedStorage/Compartido/Estado")
local Equipo = require("@game/ReplicatedStorage/Compartido/Buceo/Equipo")

local Espejo = {}

local MAX_SUCESOS = 30
local TOPE_METROS = 100000

local function avisar(lista, ...)
	for _, fn in lista do
		task.spawn(fn, ...)
	end
end

-- Devuelve un desconectador.
local function suscribir(lista, fn)
	table.insert(lista, fn)
	return function()
		local i = table.find(lista, fn)
		if i then
			table.remove(lista, i)
		end
	end
end

local function finito(x)
	return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

-- `vivo` = { oxigeno, oxigenoMax, metros, captura = { id, progreso } | nil, anillo }. Devuelve una copia
-- recortada o nil si no tiene la forma.
local function validarVivo(v)
	if type(v) ~= "table" or not finito(v.oxigeno) or not finito(v.oxigenoMax) or not finito(v.metros) then
		return nil
	end
	local max = math.clamp(v.oxigenoMax, 1, 1e6)
	local r = {
		oxigeno = math.clamp(v.oxigeno, 0, max),
		oxigenoMax = max,
		metros = math.clamp(v.metros, 0, TOPE_METROS),
		anillo = 0,
	}
	if finito(v.anillo) and v.anillo >= 0 and v.anillo <= 50 then
		r.anillo = math.floor(v.anillo)
	end
	local c = v.captura
	if type(c) == "table" and finito(c.id) and finito(c.progreso) then
		r.captura = { id = math.floor(c.id), progreso = math.clamp(c.progreso, 0, 1) }
	end
	return r
end

function Espejo.nuevo()
	local plano = nil
	local estado, vivo = nil, nil
	local pases = Estado.pasesVacios()
	local equipo, firmaEquipo = nil, nil
	local cambios, sucesos, vivos, todos, avisosSrv = {}, {}, {}, {}, {}
	local espejo = {}

	local function validarPases(p)
		local r = Estado.pasesVacios()
		if type(p) == "table" then
			for _, clave in Estado.CLAVES_PASE do
				r[clave] = p[clave] == true
			end
		end
		return r
	end

	-- Lo unico del estado que mueve el equipo: mejoras, pases y si hay boosts prendidos.
	local function firma()
		local partes = {}
		local mejoras = estado and estado.mejoras or {}
		local ids = {}
		for id in mejoras do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			table.insert(partes, id .. "=" .. mejoras[id])
		end
		for _, clave in Estado.CLAVES_PASE do
			table.insert(partes, if pases[clave] then clave else "")
		end
		local b = estado and estado.boosts or {}
		table.insert(partes, if (b.oxigeno or 0) > 0 then "o" else "")
		table.insert(partes, if (b.suerte or 0) > 0 then "s" else "")
		return table.concat(partes, ",")
	end

	-- Aplica un mensaje de Sincro ("todo" | "parche" | "aviso"); la respuesta de Pedir usa la misma forma.
	function espejo.recibir(msg)
		if type(msg) ~= "table" then
			return
		end
		if msg.t == "aviso" then
			if type(msg.clave) == "string" then
				avisar(avisosSrv, msg.clave)
			end
			return
		end
		local claves = {}
		if msg.t == "todo" then
			if type(msg.estado) ~= "table" then
				return
			end
			plano = Sincro.copiar(msg.estado)
			for k in plano do
				claves[k] = true
			end
		elseif msg.t == "parche" and plano and type(msg.claves) == "table" then
			Sincro.fusionar(plano, msg.claves)
			for k in msg.claves do
				claves[k] = true
			end
			if type(msg.quitar) == "table" then
				for _, k in msg.quitar do
					if table.find(Guardado.CLAVES, k) then
						plano[k] = nil
						claves[k] = true
					end
				end
			end
		else
			return
		end
		if msg.pases ~= nil then
			pases = validarPases(msg.pases)
		end
		local ok, nuevo = Guardado.deserializar(plano, true)
		if not ok then
			-- No se pisa lo ultimo bueno con algo que no valida: se descarta el plano roto.
			warn("[GoDeeper] espejo-invalido")
			return
		end
		estado = nuevo
		local nueva = firma()
		if nueva ~= firmaEquipo then
			firmaEquipo = nueva
			equipo = nil
		end
		local hayVivo = false
		if msg.vivo ~= nil then
			local v = validarVivo(msg.vivo)
			if v then
				vivo = v
				hayVivo = true
			end
		end
		if msg.t == "todo" then
			avisar(todos)
		end
		avisar(cambios, claves)
		if hayVivo then
			avisar(vivos, vivo)
		end
		if type(msg.sucesos) == "table" then
			for i, s in ipairs(msg.sucesos) do
				if i > MAX_SUCESOS then
					break
				end
				local real = Guardado.dePlano(s)
				if type(real) == "table" and type(real.tipo) == "string" then
					avisar(sucesos, real)
				end
			end
		end
	end

	function espejo.estado()
		return estado
	end
	function espejo.pases()
		return pases
	end
	function espejo.vivo()
		return vivo
	end
	-- Equipo.calcular del estado actual, cacheado hasta que cambian mejoras, pases o un boost se prende o se apaga.
	function espejo.equipo()
		if not estado then
			return nil
		end
		if not equipo then
			equipo = Equipo.calcular(estado.mejoras, pases, estado.boosts)
		end
		return equipo
	end
	function espejo.listo()
		return estado ~= nil
	end
	function espejo.ahora()
		return workspace:GetServerTimeNow()
	end
	function espejo.alCambiar(fn)
		return suscribir(cambios, fn)
	end
	function espejo.alSuceso(fn)
		return suscribir(sucesos, fn)
	end
	function espejo.alVivo(fn)
		return suscribir(vivos, fn)
	end
	-- Llego el mensaje completo de entrada (la primera vez y cada vez que el servidor lo reenvia): fn().
	function espejo.alTodo(fn)
		return suscribir(todos, fn)
	end
	-- Avisos del servidor (Protocolo.AVISOS): fn(clave).
	function espejo.alAviso(fn)
		return suscribir(avisosSrv, fn)
	end
	return espejo
end

return Espejo
