--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local Datos = require("../src/ServerScriptService/Servidor/Puro/Datos")
local Estado = require(C .. "Estado")
local Guardado = require(C .. "Guardado")
local Sincro = require(C .. "Sincro")
local t = Marco.nuevo("servidor_datos")

local UID = 42
local CLAVE = "p_42"

-- Un DataStore falso: copia lo que entra y sale (como la serializacion real) y cuenta las escrituras.
local function mundo()
	local m = { t = 1000, esperas = {}, datos = {}, fallar = 0, escrituras = {} }
	m.reloj = function()
		return m.t
	end
	m.esperar = function(s)
		table.insert(m.esperas, s)
		m.t += s
	end
	m.almacen = {
		actualizar = function(clave, transformar, userId)
			if m.fallar > 0 then
				m.fallar -= 1
				error("caida del almacen")
			end
			assert(userId == UID)
			local nuevo = transformar(Sincro.copiar(m.datos[clave]))
			if nuevo ~= nil then
				m.datos[clave] = Sincro.copiar(nuevo)
				table.insert(m.escrituras, m.t)
			end
			return true
		end,
	}
	m.nuevo = function(job, ttl)
		return Datos.nuevo({ almacen = m.almacen, reloj = m.reloj, esperar = m.esperar, job = job, ttl = ttl or 600, prefijo = "p_" })
	end
	return m
end

local function partida(monedas)
	local e = Estado.nuevo(1000, 7)
	e.monedas = monedas
	return e
end

t:prueba("partida nueva: carga sin datos y toma la sesion", function()
	local m = mundo()
	local d = m.nuevo("A")
	local ok, estado = d:cargar(UID)
	t:igual(ok, true)
	t:igual(estado, nil, "nueva")
	t:igual(m.datos[CLAVE].sesion.job, "A")
	t:igual(m.datos[CLAVE].formato, 1)
	t:verdadero(d:cargada(UID))
end)

t:prueba("guardar y volver a cargar en otro servidor: igual", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	local e = partida(1234)
	t:igual(a:guardar(UID, e, { final = true }), true)
	t:igual(m.datos[CLAVE].sesion, nil, "al salir se libera")
	t:verdadero(not a:cargada(UID))
	local b = m.nuevo("B")
	local antes = #m.esperas
	local ok, cargado = b:cargar(UID)
	t:igual(ok, true)
	t:igual(#m.esperas, antes, "libre: no espera")
	t:igual(Guardado.serializar(cargado), Guardado.serializar(e))
	t:igual(m.datos[CLAVE].sesion.job, "B")
end)

t:prueba("error al cargar: falla y nunca escribe nada", function()
	local m = mundo()
	m.datos[CLAVE] = { formato = 1, estado = Guardado.serializar(partida(5)) }
	local guardado = Sincro.copiar(m.datos[CLAVE])
	m.fallar = 3
	local d = m.nuevo("A")
	local ok, motivo = d:cargar(UID)
	t:igual(ok, false)
	t:igual(motivo, "error")
	t:igual(d:guardar(UID, partida(0)), false)
	t:igual(d:guardar(UID, partida(0), { final = true }), false)
	t:igual(#m.escrituras, 0)
	t:igual(m.datos[CLAVE], guardado, "la partida queda intacta")
end)

t:prueba("reintentos: dos caidas y despues anda, con espera creciente", function()
	local m = mundo()
	m.fallar = 2
	local d = m.nuevo("A")
	t:igual(d:cargar(UID), true)
	t:igual(m.esperas, { 1, 2 })
end)

t:prueba("datos rotos: falla cerrada, no se toca", function()
	local m = mundo()
	local plano = Guardado.serializar(partida(5))
	plano.monedas = "no es un numero"
	m.datos[CLAVE] = { formato = 1, estado = plano, sesion = { job = "Z", t = 1 } }
	local guardado = Sincro.copiar(m.datos[CLAVE])
	local d = m.nuevo("A")
	local ok, motivo = d:cargar(UID)
	t:igual(ok, false)
	t:igual(motivo, "invalido")
	t:igual(d:guardar(UID, partida(1)), false)
	t:igual(#m.escrituras, 0)
	t:igual(m.datos[CLAVE], guardado)
end)

t:prueba("formato 2 o registro que no es tabla: falla cerrada", function()
	for _, raro in { { formato = 2, estado = {} }, "texto", 5 } do
		local m = mundo()
		m.datos[CLAVE] = raro
		local d = m.nuevo("A")
		local ok, motivo = d:cargar(UID)
		t:igual(ok, false)
		t:igual(motivo, "invalido")
		t:igual(#m.escrituras, 0)
		t:igual(m.datos[CLAVE], raro)
	end
end)

t:prueba("sesion de otro servidor fresca: espera 6 veces y falla sin escribir", function()
	local m = mundo()
	m.datos[CLAVE] = { formato = 1, estado = Guardado.serializar(partida(9)), sesion = { job = "B", t = 1000 } }
	local d = m.nuevo("A")
	local ok, motivo = d:cargar(UID)
	t:igual(ok, false)
	t:igual(motivo, "ocupado")
	t:igual(m.esperas, { 5, 5, 5, 5, 5, 5 })
	t:igual(#m.escrituras, 0)
	t:igual(m.datos[CLAVE].sesion.job, "B")
end)

t:prueba("sesion de otro que vence mientras espera: la toma", function()
	local m = mundo()
	m.datos[CLAVE] = { formato = 1, estado = Guardado.serializar(partida(9)), sesion = { job = "B", t = 1000 } }
	local d = m.nuevo("A", 12)
	local ok, e = d:cargar(UID)
	t:igual(ok, true)
	t:igual(m.esperas, { 5, 5, 5 })
	t:igual(m.datos[CLAVE].sesion.job, "A")
	t:igual(e.monedas, 9)
end)

t:prueba("sesion perdida al guardar: no escribe y avisa", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	m.datos[CLAVE].sesion = { job = "B", t = m.t }
	local antes = Sincro.copiar(m.datos[CLAVE])
	local ok, motivo = a:guardar(UID, partida(77))
	t:igual(ok, false)
	t:igual(motivo, "perdida")
	t:igual(m.datos[CLAVE], antes)
	t:verdadero(not a:cargada(UID))
	t:igual(a:guardar(UID, partida(77)), false, "despues ya no intenta")
end)

t:prueba("7 s entre escrituras de la misma clave (tambien la final)", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	local cargaEn = m.escrituras[1]
	m.t += 1
	a:guardar(UID, partida(1))
	m.t += 2
	a:guardar(UID, partida(2), { final = true })
	t:igual(#m.escrituras, 3)
	t:verdadero(m.escrituras[2] - cargaEn >= 7, "segunda")
	t:verdadero(m.escrituras[3] - m.escrituras[2] >= 7, "final")
	t:igual(m.datos[CLAVE].sesion, nil)
end)

t:prueba("guardar marca guardadoEn con la hora del servidor", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	local e = partida(1)
	m.t = 5000
	a:guardar(UID, e)
	t:igual(e.guardadoEn, m.t)
	t:igual(m.datos[CLAVE].estado.guardadoEn, m.t)
end)

t:prueba("nunca escribe una partida que despues no se podria cargar", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	local e = partida(1)
	e.monedas = 0 / 0
	local ok = a:guardar(UID, e)
	t:igual(ok, false)
	t:igual(#m.escrituras, 1, "solo la de la carga")
	t:verdadero(a:cargada(UID), "sigue cargada: el proximo guardado bueno vale")
end)

t:prueba("caida del almacen al guardar: reintenta y, si sigue, falla sin trabar", function()
	local m = mundo()
	local a = m.nuevo("A")
	a:cargar(UID)
	m.fallar = 3
	t:igual(a:guardar(UID, partida(1)), false)
	t:igual(a:guardar(UID, partida(2)), true, "la siguiente anda")
	t:igual(m.datos[CLAVE].estado.monedas, 2)
end)

t:prueba("liberar (salio antes de terminar): suelta la sesion sin tocar la partida", function()
	local m = mundo()
	local plano = Guardado.serializar(partida(3))
	m.datos[CLAVE] = { formato = 1, estado = plano }
	local a = m.nuevo("A")
	a:cargar(UID)
	a:liberar(UID)
	t:igual(m.datos[CLAVE].sesion, nil)
	t:igual(m.datos[CLAVE].estado, plano)
	t:verdadero(not a:cargada(UID))
end)

t:prueba("presupuesto bajo: espera antes de escribir", function()
	local m = mundo()
	local presupuesto = 0
	m.almacen.presupuesto = function()
		presupuesto += 1
		return if presupuesto >= 3 then 5 else 0
	end
	local a = m.nuevo("A")
	t:igual(a:cargar(UID), true)
	t:igual(m.esperas, { 1, 1 })
end)

t:fin()
