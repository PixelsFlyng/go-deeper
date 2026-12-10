--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local B = C .. "Buceo/"
local Estado = require(C .. "Estado")
local Guardado = require(C .. "Guardado")
local Partida = require(B .. "Partida")
local Consejo = require(B .. "Consejo")
local Equipo = require(B .. "Equipo")
local Zonas = require(B .. "Datos/Zonas")
local Criaturas = require(B .. "Datos/Criaturas")
local Jefes = require(B .. "Datos/Jefes")
local Mejoras = require(B .. "Datos/Mejoras")
local t = Marco.nuevo("buceo_partida")

local function nueva(pases)
	local p = Partida.nuevo(Estado.nuevo(1000, 7), { pases = pases })
	local sucesos = {}
	p:on("*", function(s)
		table.insert(sucesos, s)
	end)
	return p, sucesos
end

local function ultimo(sucesos, tipo)
	for i = #sucesos, 1, -1 do
		if sucesos[i].tipo == tipo then
			return sucesos[i]
		end
	end
	return nil
end

local function copia(v)
	return Guardado.dePlano(Guardado.aPlano(v))
end

t:prueba("valor de cada clave segun los datos; 0 si no existe", function()
	t:igual(Partida.valor("luz-shallows"), Zonas.porId.shallows.luces.valor)
	t:igual(Partida.valor("glimmerfish"), Criaturas.porId.glimmerfish.valor)
	t:igual(Partida.valor("tesoro-cangrejo"), Jefes.porId.cangrejo.tesoros.valor)
	for _, raro in { "luz-nada", "tesoro-nada", "nada", "", 5, nil, string.rep("a", 50) } do
		t:igual(Partida.valor(raro), 0, tostring(raro))
	end
end)

t:prueba("agregar respeta la capacidad y avisa mochila llena", function()
	local p, s = nueva()
	local cap = p:capacidad()
	local r = p:agregar("luz-shallows", cap - 1)
	t:igual(r, { ok = true, agregados = cap - 1 })
	t:igual(ultimo(s, "agarro").n, cap - 1)
	r = p:agregar("glimmerfish", 5)
	t:igual(r, { ok = true, agregados = 1 })
	t:verdadero(p:llena())
	r = p:agregar("luz-shallows", 1)
	t:igual(r, { ok = false, agregados = 0 })
	t:igual(s[#s].tipo, "mochilaLlena")
	t:igual(p:ocupado(), cap)
	t:igual(p:estado().stats.luces, cap - 1)
	t:igual(p:estado().stats.capturas, 1)
end)

-- S1, S10
t:prueba("agregar con datos raros no cambia nada", function()
	local p, s = nueva()
	local antes = copia(p:estado())
	for _, args in { { "nada", 1 }, { "luz-shallows", 0 }, { "luz-shallows", -1 }, { "luz-shallows", 1.5 },
		{ "luz-shallows", 0 / 0 }, { "luz-shallows", math.huge }, { "luz-shallows", 1e9 }, { nil, 1 }, { {}, 1 } } do
		t:igual(p:agregar(args[1], args[2]).ok, false, tostring(args[1]) .. " " .. tostring(args[2]))
	end
	t:igual(p:estado(), antes)
	t:igual(#s, 0)
end)

t:prueba("vender con y sin venta2 (C34)", function()
	local p, s = nueva()
	p:agregar("luz-shallows", 3)
	p:agregar("lanternray", 1)
	local esperado = Partida.valor("luz-shallows") * 3 + Partida.valor("lanternray")
	t:igual(p:vender(), { ok = true, monedas = esperado, tesoros = 0 })
	t:igual(p:estado().monedas, esperado)
	t:igual(p:estado().mochila, {})
	t:igual(p:estado().stats.vendido, esperado)
	t:igual(ultimo(s, "vendio").items, 4)
	t:igual(p:vender(), { ok = false, monedas = 0, tesoros = 0 })

	local p2 = nueva({ venta2 = true })
	p2:agregar("luz-shallows", 3)
	t:igual(p2:vender().monedas, Partida.valor("luz-shallows") * 3 * 2)
end)

t:prueba("vender informa cuanto dieron los tesoros (C58), con y sin venta2", function()
	for _, venta2 in { false, true } do
		local p, s = nueva({ venta2 = venta2 })
		local k = if venta2 then 2 else 1
		p:agregar("tesoro-cangrejo", 3)
		p:agregar("luz-shallows", 2)
		local tes = Partida.valor("tesoro-cangrejo") * 3 * k
		local r = p:vender()
		t:igual(r.tesoros, tes)
		t:igual(r.monedas, tes + Partida.valor("luz-shallows") * 2 * k)
		t:igual(ultimo(s, "vendio").tesoros, tes)
		t:igual(ultimo(s, "vendio").monedas, r.monedas)
	end
	local p = nueva()
	p:agregar("luz-shallows", 1)
	t:igual(p:vender().tesoros, 0)
end)

t:prueba("autoventa vende en el acto y la mochila no se llena", function()
	local p, s = nueva({ autoventa = true, venta2 = true })
	local r = p:agregar("luz-twilight", 50)
	t:igual(r, { ok = true, agregados = 50 })
	t:igual(p:estado().mochila, {})
	t:igual(p:estado().monedas, Partida.valor("luz-twilight") * 50 * 2)
	t:igual(ultimo(s, "agarro").monedas, p:estado().monedas)
	t:igual(p:estado().stats.vendido, p:estado().monedas)
end)

t:prueba("boost de suerte: cada tesoro paga al instante un 50 % extra", function()
	local p, s = nueva()
	p:otorgarProducto("boostSuerte")
	p:agregar("tesoro-anguila", 2)
	local extra = math.floor(Partida.valor("tesoro-anguila") * 2 * 0.5)
	t:igual(p:estado().monedas, extra)
	t:igual(ultimo(s, "agarro").monedas, extra)
	t:igual(p:estado().mochila["tesoro-anguila"], 2)
	t:igual(p:estado().stats.tesoros, 2)
	p:agregar("luz-shallows", 1)
	t:igual(p:estado().monedas, extra, "las luces no tienen extra")
end)

-- C32
t:prueba("perder la mitad redondea a favor del jugador; monedas y mejoras quedan", function()
	local p, s = nueva()
	p:estado().monedas = 500
	p:estado().mejoras.tanque = 2
	p:agregar("luz-shallows", 5)
	p:agregar("glimmerfish", 1)
	p:agregar("bubblejelly", 2)
	local r = p:perderMitad(60)
	t:igual(r.perdidos, { ["luz-shallows"] = 2, bubblejelly = 1 })
	t:igual(p:estado().mochila, { ["luz-shallows"] = 3, glimmerfish = 1, bubblejelly = 1 })
	t:igual(p:estado().monedas, 500)
	t:igual(p:estado().mejoras.tanque, 2)
	t:igual(p:estado().stats.sinAire, 1)
	local ev = ultimo(s, "sinAire")
	t:igual(ev.perdidos, r.perdidos)
	t:igual(ev.consejo, Consejo.TEXTOS.tanque)
	t:igual(p:perderMitad().perdidos, { ["luz-shallows"] = 1 })
end)

-- C36
t:prueba("comprar con y sin plata, al maximo e ids raros", function()
	local p, s = nueva()
	local costo = p:costoMejora("tanque")
	t:igual(costo, Mejoras.costo("tanque", 0))
	t:igual(p:comprarMejora("tanque"), { ok = false, motivo = "Need " .. costo .. " more coins" })
	p:sumarMonedas(costo + 3)
	t:igual(p:comprarMejora("tanque"), { ok = true })
	t:igual(p:estado().monedas, 3)
	t:igual(p:estado().mejoras.tanque, 1)
	t:igual(p:estado().guia.hecha, true)
	t:igual(ultimo(s, "mejora"), { tipo = "mejora", id = "tanque", nivel = 1 })
	t:verdadero(p:equipo().oxigenoMax > Equipo.calcular({}, nil, nil).oxigenoMax, "el equipo se recalcula")

	p:estado().mejoras.red = Mejoras.porId.red.max
	t:igual(p:costoMejora("red"), nil)
	t:igual(p:comprarMejora("red"), { ok = false, motivo = "Max level" })
	local antes = copia(p:estado())
	for _, raro in { "nada", "", 5, nil, 0 / 0, {}, "TANQUE" } do
		t:igual(p:comprarMejora(raro).ok, false, tostring(raro))
		t:igual(p:costoMejora(raro), nil)
	end
	t:igual(p:estado(), antes)
end)

t:prueba("los costos crecen suave y proximaMejora es la mas barata", function()
	for _, m in Mejoras.LISTA do
		local prev = Mejoras.costo(m.id, 0)
		t:verdadero(prev >= 1, m.id)
		for n = 1, m.max - 1 do
			local c = Mejoras.costo(m.id, n)
			t:verdadero(c >= prev and c <= prev * 1.5 + 1, m.id .. " " .. n)
			prev = c
		end
		t:igual(Mejoras.costo(m.id, m.max), nil)
		t:igual(Mejoras.costo(m.id, -1), nil)
		t:igual(Mejoras.costo(m.id, 1.5), nil)
	end
	local e = Estado.nuevo(0)
	local prox = Partida.proximaMejora(e, nil)
	local minimo = math.huge
	for _, m in Mejoras.LISTA do
		minimo = math.min(minimo, Mejoras.costo(m.id, 0))
	end
	t:igual(prox.costo, minimo)
	t:igual(prox.falta, minimo)
	e.monedas = minimo + 10
	t:igual(Partida.proximaMejora(e, nil).falta, 0)
	for _, m in Mejoras.LISTA do
		e.mejoras[m.id] = m.max
	end
	t:igual(Partida.proximaMejora(e, nil), nil)
end)

t:prueba("vencerJefe da el botin una sola vez y no toca nada mas (C40, C41)", function()
	local p, s = nueva()
	t:igual(p:vencerJefe("cangrejo"), { ok = true })
	t:igual(p:estado().monedas, Jefes.porId.cangrejo.botin)
	t:igual(p:estado().jefes, { cangrejo = true })
	t:igual(ultimo(s, "jefeVencido"), { tipo = "jefeVencido", id = "cangrejo", botin = Jefes.porId.cangrejo.botin })
	t:igual(p:vencerJefe("cangrejo").ok, false)
	t:igual(p:estado().monedas, Jefes.porId.cangrejo.botin)
	t:igual(p:vencerJefe("anguila", 123.9), { ok = true })
	t:igual(p:estado().monedas, Jefes.porId.cangrejo.botin + 123)
	for _, raro in { { "nada" }, { nil }, { "pulpo", -5 }, { "pulpo", 0 / 0 }, { "pulpo", "mucho" } } do
		t:igual(p:vencerJefe(raro[1], raro[2]).ok, false)
	end
	t:igual(p:estado().jefes.pulpo, nil)
end)

t:prueba("Partida.nuevo normaliza items y mejoras que no existen", function()
	local e = Estado.nuevo(0)
	e.mochila = { ["luz-shallows"] = 3, ["luz-vieja"] = 2, fosil = 1, glimmerfish = 0 }
	e.mejoras = { tanque = 9999, viejo = 3, aletas = 2 }
	local p = Partida.nuevo(e, {})
	t:igual(p:estado().mochila, { ["luz-shallows"] = 3 })
	t:igual(p:estado().mejoras, { tanque = Mejoras.porId.tanque.max, aletas = 2 })
end)

t:prueba("otorgarProducto suma el boost sin importar donde este (S11), y apaga el equipo al vencer", function()
	local p, s = nueva()
	local base = p:equipo().oxigenoMax
	t:igual(p:otorgarProducto("boostOxigeno"), { ok = true })
	t:igual(ultimo(s, "boost"), { tipo = "boost", clave = "boostOxigeno", seg = 900 })
	t:cerca(p:equipo().oxigenoMax, base * 1.5, 1e-9)
	t:igual(p:otorgarProducto("nada").ok, false)
	p:avanzar(899)
	t:cerca(p:equipo().oxigenoMax, base * 1.5, 1e-9)
	p:avanzar(2)
	t:igual(p:equipo().oxigenoMax, base)
	t:igual(p:estado().boosts.oxigeno, 0)
	t:igual(p:estado().jefes, {}, "ningun producto toca los jefes (C46)")
end)

t:prueba("fijarPases emite pase por cada uno nuevo, salvo silencioso, y no toca jefes", function()
	local p, s = nueva()
	p:fijarPases({ mochila2 = true, venta2 = true }, { silencioso = true })
	t:igual(#s, 0)
	t:igual(p:capacidad(), Equipo.calcular({}, { mochila2 = true }, nil).capacidad)
	p:fijarPases({ mochila2 = true, venta2 = true, autoventa = true, dronExtra = "si" })
	t:igual(#s, 1)
	t:igual(s[1], { tipo = "pase", clave = "autoventa" })
	t:igual(p:pases().dronExtra, false)
	p:pases().venta2 = false
	t:igual(p:pases().venta2, true, "pases() devuelve una copia")
	t:igual(p:estado().jefes, {})
end)

t:prueba("record, anotar, ajustes, guia y serializar", function()
	local p, s = nueva()
	p:anotarProfundidad(4.6)
	t:igual(p:estado().record, 4)
	t:igual(ultimo(s, "record"), nil, "no avisa antes de cruzar los 10 m")
	p:anotarProfundidad(12)
	t:igual(ultimo(s, "record").metros, 12)
	local n = #s
	p:anotarProfundidad(15)
	t:igual(#s, n, "no avisa en cada metro")
	p:anotarProfundidad(0 / 0)
	p:anotarProfundidad(-3)
	t:igual(p:estado().record, 15)
	t:igual(p:anotar("bajadas", 1), { ok = true })
	t:igual(p:anotar("nada", 1).ok, false)
	t:igual(p:anotar("bajadas", -1).ok, false)
	t:igual(p:estado().stats.bajadas, 1)
	t:igual(p:fijarAjuste("sonido", false), { ok = true })
	t:igual(p:fijarAjuste("texto", 3), { ok = true })
	t:igual(p:fijarAjuste("texto", 4).ok, false)
	t:igual(p:fijarAjuste("sonido", 1).ok, false)
	t:igual(p:fijarAjuste("nada", true).ok, false)
	t:igual(p:estado().ajustes, { sonido = false, musica = true, movimiento = false, texto = 3 })
	t:igual(p:saltearGuia(), { ok = true })
	t:igual(p:estado().guia.hecha, true)
	t:igual(p:sumarMonedas(-5).ok, false)
	t:igual(p:sumarMonedas(0 / 0).ok, false)
	p:sumarMonedas(1e20)
	t:igual(p:estado().monedas, 0)
	p:sumarMonedas(Estado.TOPE_MONEDAS)
	p:sumarMonedas(1000)
	t:igual(p:estado().monedas, Estado.TOPE_MONEDAS)
	local ok = Guardado.deserializar(Guardado.aPlano(p:serializar()))
	t:verdadero(ok, "lo serializado valida")
end)

-- C42
t:prueba("consejos en ingles y con el puesto", function()
	local base = Equipo.calcular({}, nil, nil)
	t:igual(Consejo.criatura(base, "abyssseraph"), Consejo.TEXTOS.red)
	t:igual(Consejo.criatura(base, "glimmerfish"), nil)
	t:igual(Consejo.criatura(base, "nada"), nil)
	t:igual(Consejo.oscuridad(base, 3), Consejo.TEXTOS.luz)
	t:igual(Consejo.oscuridad(base, 1), nil)
	t:igual(Consejo.oscuridad(Equipo.calcular({ linterna = 30 }, nil, nil), 3), nil)
	local e = Estado.nuevo(0)
	t:igual(Consejo.jefe(e, nil, "anguila"), Consejo.TEXTOS.arpon)
	e.mejoras.arpon = 40
	e.mejoras.dron = 25
	t:igual(Consejo.jefe(e, nil, "pulpo"), Consejo.TEXTOS.tanque)
	e.mejoras.tanque = 40
	e.mejoras.aletas = 30
	t:igual(Consejo.jefe(e, nil, "pulpo"), nil)
	e.jefes.pulpo = true
	t:igual(Consejo.jefe(e, nil, "pulpo"), nil, "un jefe vencido no tiene consejo")
	t:igual(Consejo.jefe(e, nil, "nada"), nil)
	t:igual(Consejo.sinAire(Estado.nuevo(0), nil, 50), Consejo.TEXTOS.tanque)
	t:igual(Consejo.sinAire(e, nil, 50), nil, "con el tanque al maximo no hay consejo")
	t:igual(Consejo.sinAire(Estado.nuevo(0), nil, 0), nil)
	for _, texto in Consejo.TEXTOS do
		t:verdadero(string.match(texto, "^[\32-\126]+$") ~= nil and (string.find(texto, "Forge") or string.find(texto, "Workshop")) ~= nil, texto)
	end
end)

-- C38: todo es dato
t:prueba("los datos son coherentes entre si", function()
	t:verdadero(#Zonas.LISTA >= 3)
	local zonaDe = {}
	for i, z in Zonas.LISTA do
		zonaDe[z.id] = i
		t:verdadero(Jefes.porId[z.jefe] ~= nil, "jefe de " .. z.id)
		t:igual(Jefes.porId[z.jefe].zona, z.id)
		for _, id in z.criaturas do
			t:igual(Criaturas.porId[id].zona, z.id, id)
		end
		t:igual(Zonas.deMetros(z.desde), i)
		t:verdadero(string.match("luz-" .. z.id, "^[A-Za-z0-9_%-]+$") ~= nil and #("luz-" .. z.id) <= 40)
	end
	t:igual(Zonas.deMetros(-5), 1)
	t:igual(Zonas.deMetros(1e9), #Zonas.LISTA)
	t:igual(Zonas.deMetros(0 / 0), 1)
	for _, c in Criaturas.LISTA do
		t:verdadero(zonaDe[c.zona] ~= nil and c.rareza >= 1 and c.rareza <= 4 and #c.id <= 40, c.id)
		t:verdadero(({ pez = 1, medusa = 1, calamar = 1, anguila = 1, raya = 1 })[c.forma] ~= nil, c.id)
	end
	-- mas raras y valiosas cuanto mas hondo: lo comun de cada zona vale mas que lo comun de la anterior
	for i = 2, #Zonas.LISTA do
		local a, b = Criaturas.porId[Zonas.LISTA[i - 1].criaturas[1]], Criaturas.porId[Zonas.LISTA[i].criaturas[1]]
		t:verdadero(b.valor > a.valor and b.nivelRed >= a.nivelRed, Zonas.LISTA[i].id)
		t:verdadero(Zonas.LISTA[i].luces.valor > Zonas.LISTA[i - 1].luces.valor)
	end
	for _, j in Jefes.LISTA do
		t:verdadero(#j.ataques >= 3 and #j.ataques <= 4, j.id)
		t:igual(Jefes.vidaMax(j, 1), j.vida)
		t:cerca(Jefes.vidaMax(j, 3), j.vida * (1 + 2 * j.vidaPorJugador), 1e-9)
	end
	for _, m in Mejoras.LISTA do
		t:verdadero(({ taller = 1, forja = 1, hangar = 1 })[m.puesto] ~= nil, m.id)
	end
end)

t:prueba("los ataques de los jefes son los del contrato", function()
	-- id, tipo, aviso, duracion, pausa, radio, cantidad (el danio lo ajusta la economia)
	local function a(j, i)
		local x = Jefes.porId[j].ataques[i]
		return { x.id, x.tipo, x.aviso, x.duracion, x.pausa, x.radio, x.cantidad }
	end
	t:igual(a("cangrejo", 1), { "golpe", "area", 2.2, 0.5, 1.6, 14, 1 })
	t:igual(a("cangrejo", 2), { "embestida", "embestida", 2.0, 0.6, 1.6, 8, 1 })
	t:igual(a("cangrejo", 3), { "lluvia", "lluvia", 2.4, 0.6, 1.8, 10, 3 })
	t:igual(a("anguila", 1), { "embestida", "embestida", 1.9, 0.6, 1.4, 9, 1 })
	t:igual(a("anguila", 2), { "pulso", "pulso", 2.2, 0.6, 1.4, 22, 1 })
	t:igual(a("anguila", 3), { "lluvia", "lluvia", 2.2, 0.6, 1.6, 10, 3 })
	t:igual(a("pulpo", 1), { "golpe", "area", 1.9, 0.5, 1.2, 15, 1 })
	t:igual(a("pulpo", 2), { "embestida", "embestida", 1.8, 0.6, 1.2, 10, 1 })
	t:igual(a("pulpo", 3), { "pulso", "pulso", 2.0, 0.6, 1.3, 24, 1 })
	t:igual(a("pulpo", 4), { "lluvia", "lluvia", 2.0, 0.6, 1.4, 11, 4 })
	for _, j in Jefes.LISTA do
		for _, x in j.ataques do
			t:igual(x.expuesto, nil, j.id)
			t:verdadero(x.danio > 0 and x.danio < 0.5, j.id .. " " .. x.id)
		end
		t:igual(j.burbujas, nil, j.id)
	end
end)

t:prueba("una zona de mas se arma sin tocar codigo", function()
	local lista = table.clone(Zonas.LISTA)
	table.insert(lista, {
		id = "abismo", nombre = "Abyss", desde = 600, hasta = 1000, matiz = 291, oscuridad = 0.97,
		ambiente = { 4, 4, 8 }, agua = { 20, 10, 40 }, transparencia = 0.85, niebla = 30, nieblaColor = { 2, 1, 6 },
		luzMinima = 50, luces = { cantidad = 200, valor = 300, reaparece = 20, color = { 255, 224, 138 } },
		criaturas = { "abyssseraph" }, cantidadCriaturas = 10, jefe = "pulpo",
	})
	local Z = Zonas.armar(lista)
	t:igual(#Z.LISTA, #Zonas.LISTA + 1)
	t:igual(Z.porId.abismo.hasta, 1000)
	t:igual(Z.deMetros(700), #Z.LISTA)
	t:igual(Z.deMetros(50), 1)
	t:falla(function()
		local mal = table.clone(Zonas.LISTA)
		table.insert(mal, { id = "hueco", desde = 700, hasta = 800 })
		Zonas.armar(mal)
	end)
	-- y el juego recorre las zonas que haya, sin indices fijos
	local p = nueva()
	for _, z in Zonas.LISTA do
		t:igual(p:agregar("luz-" .. z.id, 1).ok, true, z.id)
	end
end)

t:fin()
