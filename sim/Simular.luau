--!nonstrict
-- Simulacion sin Roblox del ritmo del buceo (C43, C40). No va al juego.
--   luau -O2 --codegen sim/Simular.luau -a [--horas 8] [--semilla n] [--pases todos] [--dt 0.25]
-- Un jugador solo, con la Estrategia, usando Partida, Oxigeno, Consejo y los datos de verdad.
-- Supuestos (constantes en Ritmo.SIM y Ritmo.EFICIENCIA_NADO):
--  * Nada a velocidad x EFICIENCIA_NADO; baja hasta el plan, junta ahi y sube cuando el aire que queda
--    es `reserva` x lo que cuesta subir, o cuando se llena la mochila.
--  * Luces y criaturas: su cantidad repartida en el prisma de 160 x 160 x alto de la zona, barrida con
--    un radio de (busqueda + radioRecoger) para las luces (o el del dron, si es mayor) y
--    (busqueda + alcanceRed) para las criaturas.
--    Sin otros jugadores ni luces ya agarradas (agua siempre nueva). En zonas oscuras, las criaturas
--    rinden (alcanceLuz / luzMinima)^2 si la linterna no llega.
--  * Criatura: se elige por peso; si la red no llega, sigue de largo; capturar tarda dificultad x tiempoRed.
--  * Jefe: pelea cuando Consejo no tiene nada que decir; dps y aire salen de Consejo.estimarPelea
--    (le pegan golpesRecibidos de los ataques a quien esquiva bien, golpesMalo a quien esquiva mal). Se le
--    pega siempre y el aire es solo el del tanque: se exige que alcance para margenAire peleas.
--    Tesoros: uno cada `cada` s, agarra `tesorosAgarrados` de ellos.
--  * Pueblo: `pueblo` s por vuelta para vender y comprar.
--  * Con --pases todos: los 4 pases y los dos boosts siempre activos (se vuelven a comprar al vencer).
-- Imprime una tabla corta y OK o FALLA; con falla, error() (sale con 1).
local Estado = require("../src/ReplicatedStorage/Compartido/Estado")
local Mapa = require("../src/ReplicatedStorage/Compartido/Mapa")
local Azar = require("../src/ReplicatedStorage/Compartido/Azar")
local Ritmo = require("../src/ReplicatedStorage/Compartido/Buceo/Ritmo")
local Oxigeno = require("../src/ReplicatedStorage/Compartido/Buceo/Oxigeno")
local Consejo = require("../src/ReplicatedStorage/Compartido/Buceo/Consejo")
local Partida = require("../src/ReplicatedStorage/Compartido/Buceo/Partida")
local Zonas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Criaturas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")
local Jefes = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Estrategia = require("./Estrategia")

local Simular = {}

local S = Ritmo.SIM
local METAS = {
	primera = { 0, 120 },
	jefes = { { 480, 720 }, { 2700, 4500 }, { 10800, 21600 } },
	brecha = 300,
	botin = 3,
	pelea1 = { 45, 75 },
	peleaN = { 60, 120 },
}

local function mps(studs)
	return studs / Mapa.STUDS_POR_METRO * Ritmo.EFICIENCIA_NADO
end

local function volumen(z)
	return (2 * Mapa.POZO_MEDIO) ^ 2 * (z.hasta - z.desde) * Mapa.STUDS_POR_METRO
end

-- Luces por segundo nadando por esa zona. El dron va pegado al jugador (a ~4 studs) y junta lo que
-- tiene a radioDron: barre como mucho un cilindro de 4 + radioDron (el segundo dron se superpone).
local function tasaLuces(z, eq)
	local r = math.max(S.busqueda + eq.radioRecoger, if eq.drones > 0 then 4 + eq.radioDron else 0)
	return z.luces.cantidad / volumen(z) * math.pi * r * r * eq.velocidad * Ritmo.EFICIENCIA_NADO
end

local function tasaCriaturas(z, eq)
	local r = S.busqueda + eq.alcanceRed
	local luz = if z.luzMinima > 0 then math.min(1, eq.alcanceLuz / z.luzMinima) ^ 2 else 1
	return z.cantidadCriaturas / volumen(z) * math.pi * r * r * eq.velocidad * Ritmo.EFICIENCIA_NADO * luz
end

-- cfg = { horas, semilla, pases = bool | { [clave] = bool }, boosts = bool? (por defecto, con pases = true), dt, alSuceso = fn(t, suceso, estado)? } (alSuceso: para mirar una corrida)
function Simular.simular(cfg)
	local dt = cfg.dt or 0.25
	local pases = Estado.pasesVacios()
	for k in pases do
		pases[k] = cfg.pases == true or (type(cfg.pases) == "table" and cfg.pases[k] == true)
	end
	local boosts = if cfg.boosts == nil then cfg.pases == true else cfg.boosts
	local estado = Estado.nuevo(0, cfg.semilla)
	local p = Partida.nuevo(estado, { pases = pases })
	local t, fin = 0, (cfg.horas or 8) * 3600
	if cfg.alSuceso then
		p:on("*", function(suceso)
			cfg.alSuceso(t, suceso, estado)
		end)
	end
	local azar = { azar = estado.azar }
	local r = { primera = nil, jefes = {}, brecha = 0, brechaEn = 0, botin = {}, bajadas = 0, ingresos = {}, peleas = {} }
	local puedeDesde = 0

	local function avanzar(paso)
		t += paso
		p:avanzar(paso)
		if boosts then
			for clave, boost in { boostOxigeno = "oxigeno", boostSuerte = "suerte" } do
				if estado.boosts[boost] <= 0 then
					p:otorgarProducto(clave)
				end
			end
		end
	end

	local function revisarBrecha()
		local prox = Partida.proximaMejora(estado, pases)
		if prox == nil or prox.falta == 0 then
			if t - puedeDesde > r.brecha then
				r.brecha, r.brechaEn = t - puedeDesde, puedeDesde
			end
			puedeDesde = t
		end
	end

	local function guardar(clave)
		if p:equipo().autoventa or not p:llena() then
			p:agregar(clave, 1)
		end
	end

	local function bucear(plan)
		local eq = p:equipo()
		local max = eq.oxigenoMax
		local aire, m = max, 0
		local acLuz, acCri = 0, 0
		local vb, vs = mps(eq.velocidad), mps(eq.velocidadSubida)

		local function luces(paso)
			local z = Zonas.LISTA[Zonas.deMetros(m)]
			acLuz += tasaLuces(z, eq) * paso
			while acLuz >= 1 do
				acLuz -= 1
				guardar("luz-" .. z.id)
			end
		end
		local function gastar(paso)
			aire = Oxigeno.paso(aire, m, paso, max)
			avanzar(paso)
		end
		local function debeSubir()
			return aire <= Oxigeno.viaje(m, vs) * S.reserva
		end

		-- bajar
		while m < plan.metros do
			local falta = (plan.metros - m) / vb
			local paso = math.min(dt, falta)
			-- al llegar, justo al plan (sumar vb x falta puede quedar un pelo corto y no terminar nunca)
			m = if paso >= falta then plan.metros else m + vb * paso
			luces(paso)
			gastar(paso)
		end

		if plan.jefe then
			local def = Jefes.porId[plan.jefe]
			local est = Consejo.estimarPelea(eq, plan.jefe)
			local vida, tTesoro = Jefes.vidaMax(def, 1), 0
			while vida > 0 and not debeSubir() do
				vida -= est.dps * dt
				aire = math.max(0, aire - est.porSeg * dt)
				avanzar(dt)
				tTesoro += dt
				if tTesoro >= def.tesoros.cada then
					tTesoro -= def.tesoros.cada
					if Azar.azar(azar) < S.tesorosAgarrados then
						guardar("tesoro-" .. def.id)
					end
				end
			end
			if vida <= 0 then
				local i = #r.jefes + 1
				local ingreso = 0
				for _, x in r.ingresos do
					ingreso += x / #r.ingresos
				end
				local consejoMalo = Consejo.jefe(estado, p:pases(), def.id, true) -- antes de vencerlo
				p:vencerJefe(def.id)
				r.jefes[i] = t
				local malo = Consejo.estimarPelea(eq, def.id, Ritmo.JEFE.golpesMalo)
				r.peleas[i] = {
					duracion = est.duracion, margen = est.margen, margenMalo = malo.margen,
					consejoMalo = consejoMalo,
				}
				r.botin[i] = if ingreso > 0 then def.botin / ingreso else math.huge
			end
		else
			local z = Zonas.LISTA[plan.zona]
			while not debeSubir() and (eq.autoventa or not p:llena()) do
				luces(dt)
				gastar(dt)
				acCri += tasaCriaturas(z, eq) * dt
				if acCri >= 1 then
					acCri -= 1
					local pesos = {}
					for i, id in z.criaturas do
						pesos[i] = Criaturas.porId[id].peso
					end
					local c = Criaturas.porId[z.criaturas[Azar.azarPonderado(azar, pesos)]]
					if eq.nivelRed >= c.nivelRed then
						local dur = c.dificultad * eq.tiempoRed
						if aire - Oxigeno.consumo(m) * dur > Oxigeno.viaje(m, vs) * S.reserva then
							gastar(dur)
							guardar(c.id)
						end
					end
				end
			end
		end

		-- subir
		while m > 0 do
			local falta = m / vs
			local paso = math.min(dt, falta)
			m = if paso >= falta then 0 else m - vs * paso
			if not p:llena() or eq.autoventa then
				luces(paso)
			end
			gastar(paso)
			if aire <= 0 then
				p:perderMitad(m)
				break
			end
		end
		p:anotar("bajadas", 1)
		r.bajadas += 1
	end

	while t < fin and Estrategia.proximoJefe(estado) do
		p:vender()
		revisarBrecha()
		while true do
			local id = Estrategia.elegir(p)
			if id == nil or not p:comprarMejora(id).ok then
				break
			end
			r.primera = r.primera or t
		end
		avanzar(S.pueblo)
		local plan = Estrategia.plan(p)
		local antesBajada = estado.monedas
		bucear(plan)
		-- Ingreso de una bajada completa (sin jefe): lo que vale la mochila al subir (+ lo auto-vendido).
		if plan.jefe == nil then
			local valor = estado.monedas - antesBajada
			for clave, n in estado.mochila do
				valor += Partida.valor(clave) * n * p:equipo().venta
			end
			table.insert(r.ingresos, valor)
			if #r.ingresos > 3 then
				table.remove(r.ingresos, 1)
			end
		end
	end
	r.t = t
	r.mejoras = table.clone(estado.mejoras)
	return r
end

local function minutos(s)
	return if s then string.format("%.1f min", s / 60) else "-"
end

-- Lista de { nombre, ok, valor, rango }.
function Simular.evaluar(r)
	local checks = {}
	local function check(nombre, ok, valor, rango)
		table.insert(checks, { nombre = nombre, ok = ok, valor = valor, rango = rango })
	end
	check("first loop", r.primera ~= nil and r.primera < METAS.primera[2], minutos(r.primera), "< 2 min")
	for i, rango in METAS.jefes do
		local tj = r.jefes[i]
		check("boss " .. i, tj ~= nil and tj >= rango[1] and tj <= rango[2], minutos(tj),
			minutos(rango[1]) .. " - " .. minutos(rango[2]))
	end
	check("max gap without a purchase", r.brecha <= METAS.brecha, minutos(r.brecha) .. " at " .. minutos(r.brechaEn), "<= 5 min")
	-- El aire que queda despues de bajar y antes de subir alcanza para margenAire peleas.
	for i in Jefes.LISTA do
		local f = r.peleas[i]
		check("boss " .. i .. " air / fight", f ~= nil and f.margen >= Ritmo.JEFE.margenAire,
			if f then string.format("%.2f (fight %.0f s)", f.margen, f.duracion) else "-", ">= " .. Ritmo.JEFE.margenAire)
	end
	-- La pelea: duracion a la medida del nado tosco; bueno: gana (el aire alcanza); malo: pierde y hay consejo.
	for i in Jefes.LISTA do
		local f = r.peleas[i]
		local rango = if i == 1 then METAS.pelea1 else METAS.peleaN
		check("boss " .. i .. " fight length", f ~= nil and f.duracion >= rango[1] and f.duracion <= rango[2],
			if f then string.format("%.0f s", f.duracion) else "-", rango[1] .. " - " .. rango[2] .. " s")
		check("boss " .. i .. " good: wins / bad: loses", f ~= nil and f.margen >= Ritmo.JEFE.margenAire and f.margenMalo < 1
			and f.consejoMalo ~= nil, if f then string.format("good %.2f · bad %.2f", f.margen, f.margenMalo) else "-",
			"good >= " .. Ritmo.JEFE.margenAire .. ", bad < 1")
	end
	for i in Jefes.LISTA do
		local b = r.botin[i]
		check("boss " .. i .. " loot / full dive", b ~= nil and b >= METAS.botin, if b then string.format("%.1f", b) else "-", ">= 3")
	end
	return checks
end

-- Con todos los pases y boosts juntos, ningun jefe antes de un tercio del tiempo sin pagar
-- (decision del orquestador, v2: los pases se acumulan; ninguno saltea un jefe).
function Simular.comparar(sin, con)
	local checks = {}
	for i in Jefes.LISTA do
		local a, b = sin.jefes[i], con.jefes[i]
		table.insert(checks, {
			nombre = "boss " .. i .. " with passes", ok = a ~= nil and b ~= nil and b >= a / 3,
			valor = minutos(b), rango = ">= " .. minutos(a and a / 3),
		})
	end
	return checks
end

local NUMERICOS = { ["--horas"] = "horas", ["--semilla"] = "semilla", ["--dt"] = "dt" }

function Simular.leerArgs(args)
	local a = { horas = 8, semilla = 1, pases = false, dt = 0.25 }
	local k = 1
	while k <= #args do
		local n, v = args[k], args[k + 1]
		if n == "--pases" and v == "todos" then
			a.pases = true
		elseif NUMERICOS[n] then
			a[NUMERICOS[n]] = tonumber(v)
		else
			return nil
		end
		k += 2
	end
	local function rango(x, min, max)
		return type(x) == "number" and x == x and x >= min and x <= max
	end
	if not rango(a.horas, 0.1, 48) or not rango(a.dt, 0.05, 5) or not rango(a.semilla, 1, 4294967295)
		or a.semilla % 1 ~= 0
	then
		return nil
	end
	return a
end

local function imprimir(checks)
	for _, c in checks do
		print(string.format("%s %s: %s (%s)", if c.ok then "ok   " else "FALLA", c.nombre, c.valor, c.rango))
	end
end

function Simular.main(args)
	local cfg = Simular.leerArgs(args)
	if cfg == nil then
		error("Usage: Simular.luau -a [--horas n] [--semilla n] [--pases todos] [--dt s]", 0)
	end
	print(string.format("Simulation: %g h, seed %d%s", cfg.horas, cfg.semilla, if cfg.pases then ", all passes + boosts" else ""))
	local base = Simular.simular({ horas = cfg.horas, semilla = cfg.semilla, pases = false, dt = cfg.dt })
	local checks = Simular.evaluar(base)
	if cfg.pases then
		local con = Simular.simular({ horas = cfg.horas, semilla = cfg.semilla, pases = true, dt = cfg.dt })
		for _, c in Simular.comparar(base, con) do
			table.insert(checks, c)
		end
	end
	imprimir(checks)
	local fallas = {}
	for _, c in checks do
		if not c.ok then
			table.insert(fallas, c.nombre)
		end
	end
	if #fallas > 0 then
		print("FALLA: " .. table.concat(fallas, ", "))
		error("simulation failed", 0)
	end
	print("OK")
end

if select("#", ...) > 0 then
	Simular.main({ ... })
end

return Simular
