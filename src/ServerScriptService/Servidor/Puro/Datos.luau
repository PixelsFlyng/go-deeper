--!nonstrict
-- Cargar y guardar partidas (puro: el almacen, el reloj y la espera se inyectan).
-- Registro guardado: { formato = 1, estado = plano, sesion = { job, t } | nil }.
-- Falla cerrada: si algo no se puede leer o validar, no se juega ni se escribe encima.
local Guardado = require("../../../ReplicatedStorage/Compartido/Guardado")
local Sesion = require("./Sesion")

local Datos = {}
Datos.__index = Datos

Datos.FORMATO = 1
Datos.ESPERA_SESION = 5 -- s entre intentos si la sesion es de otro servidor
Datos.INTENTOS_SESION = 6
Datos.INTENTOS = 3 -- por error del almacen, con espera creciente (1, 2 s)
Datos.ESPACIO = 7 -- s minimos entre escrituras de la misma clave

--[[ o = {
	almacen = { actualizar(clave, transformar, userId) -> ok, presupuesto() -> numero (opcional) },
	reloj = fn() -> segundos UTC, esperar = fn(seg), job = texto, ttl = segundos, prefijo = texto,
} ]]
function Datos.nuevo(o)
	return setmetatable({
		almacen = o.almacen, reloj = o.reloj, esperar = o.esperar, job = o.job,
		ttl = o.ttl, prefijo = o.prefijo or "", claves = {},
	}, Datos)
end

function Datos:clave(userId)
	return self.prefijo .. tostring(userId)
end

function Datos:cargada(userId)
	local info = self.claves[userId]
	return info ~= nil and info.cargada
end

function Datos:_esperarPresupuesto()
	local p = self.almacen.presupuesto
	if p == nil then
		return
	end
	for _ = 1, 10 do
		local ok, n = pcall(p)
		if not ok or type(n) ~= "number" or n >= 1 then
			return
		end
		self.esperar(1)
	end
end

-- UpdateAsync con reintentos. transformar(viejo) -> nuevo | nil (nil = no escribir).
function Datos:_actualizar(clave, transformar, userId)
	for i = 1, Datos.INTENTOS do
		self:_esperarPresupuesto()
		local ok, res = pcall(self.almacen.actualizar, clave, transformar, userId)
		if ok and res == true then
			return true
		end
		if i < Datos.INTENTOS then
			self.esperar(2 ^ (i - 1))
		end
	end
	return false
end

-- Toma la sesion y lee la partida. Devuelve (true, estado) o (true, nil) si es nueva,
-- o (false, motivo) con motivo "error" | "invalido" | "ocupado".
function Datos:cargar(userId)
	local clave = self:clave(userId)
	for intento = 1, Datos.INTENTOS_SESION + 1 do
		local resultado, estado
		local ok = self:_actualizar(clave, function(viejo)
			resultado, estado = nil, nil
			if viejo ~= nil then
				if type(viejo) ~= "table" or viejo.formato ~= Datos.FORMATO then
					resultado = "invalido"
					return nil
				end
				if viejo.estado ~= nil then
					local valido, e = Guardado.deserializar(viejo.estado)
					if not valido then
						resultado = "invalido"
						return nil
					end
					estado = e
				end
			end
			local ahora = self.reloj()
			if Sesion.alCargar(viejo, self.job, ahora, self.ttl) == "esperar" then
				resultado = "esperar"
				return nil
			end
			resultado = "tomada"
			return { formato = Datos.FORMATO, estado = viejo and viejo.estado, sesion = { job = self.job, t = ahora } }
		end, userId)
		if not ok then
			return false, "error"
		elseif resultado == "tomada" then
			self.claves[userId] = { cargada = true, ultima = self.reloj(), guardando = false }
			return true, estado
		elseif resultado == "invalido" then
			return false, "invalido"
		end
		if intento <= Datos.INTENTOS_SESION then
			self.esperar(Datos.ESPERA_SESION)
		end
	end
	return false, "ocupado"
end

function Datos:_escribir(userId, info, transformar)
	local falta = Datos.ESPACIO - (self.reloj() - info.ultima)
	if falta > 0 then
		self.esperar(falta)
	end
	local ok = self:_actualizar(self:clave(userId), transformar, userId)
	info.ultima = self.reloj()
	return ok
end

-- Una escritura a la vez por clave; un error adentro nunca deja la clave trabada.
function Datos:_enFila(userId, fn)
	local info = self.claves[userId]
	if info == nil or not info.cargada then
		return false, "no-cargada"
	end
	while info.guardando do
		self.esperar(0.25)
	end
	if not info.cargada then
		return false, "no-cargada"
	end
	info.guardando = true
	local ok, r1, r2 = pcall(fn, info)
	info.guardando = false
	if not ok then
		return false, "error"
	end
	return r1, r2
end

-- Guarda la partida si la sesion sigue siendo nuestra. opciones.final = true la libera.
-- Devuelve true o (false, motivo) con motivo "no-cargada" | "invalido" | "perdida" | "error".
function Datos:guardar(userId, estado, opciones)
	local final = opciones ~= nil and opciones.final == true
	return self:_enFila(userId, function(info)
		estado.guardadoEn = math.floor(self.reloj())
		local plano = Guardado.serializar(estado)
		if not Guardado.deserializar(plano) then
			return false, "invalido" -- nunca se escribe algo que despues no se podria cargar
		end
		local resultado
		local ok = self:_escribir(userId, info, function(viejo)
			if not Sesion.alGuardar(viejo, self.job) then
				resultado = "perdida"
				return nil
			end
			resultado = "ok"
			local sesion = if final then nil else { job = self.job, t = self.reloj() }
			return { formato = Datos.FORMATO, estado = plano, sesion = sesion }
		end)
		if not ok then
			return false, "error"
		elseif resultado == "perdida" then
			info.cargada = false
			return false, "perdida"
		end
		if final then
			info.cargada = false
			self.claves[userId] = nil
		end
		return true
	end)
end

-- Suelta la sesion sin tocar la partida (el jugador se fue antes de terminar de cargar).
function Datos:liberar(userId)
	return self:_enFila(userId, function(info)
		local ok = self:_escribir(userId, info, function(viejo)
			if not Sesion.alGuardar(viejo, self.job) then
				return nil
			end
			return { formato = Datos.FORMATO, estado = viejo.estado }
		end)
		info.cargada = false
		self.claves[userId] = nil
		return ok
	end)
end

return Datos
