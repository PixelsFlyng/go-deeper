--!nonstrict
-- Los jefes (datos). Vida con n peleando = vida * (1 + vidaPorJugador * (n - 1)); botin = monedas al
-- ganarle. Los ataques (tiempos en s, radio en studs, danio = fraccion del aire maximo) tienen tiempos
-- fijos (contrato con el combate y las vistas): para ajustar la economia se tocan vida, botin, tesoros y danio.
-- tipo: area | embestida | pulso | lluvia (cantidad = circulos de la lluvia). No hay burbujas: el aire es el del tanque.
local Jefes = {}

local function ataque(id, tipo, aviso, duracion, pausa, radio, danio, cantidad)
	return table.freeze({
		id = id, tipo = tipo, aviso = aviso, duracion = duracion,
		pausa = pausa, radio = radio, danio = danio, cantidad = cantidad or 1,
	})
end

local function jefe(j)
	j.color = table.freeze(j.color)
	j.tesoros = table.freeze(j.tesoros)
	j.ataques = table.freeze(j.ataques)
	return table.freeze(j)
end

Jefes.LISTA = table.freeze({
	jefe({
		id = "cangrejo", nombre = "Old Pincer", zona = "shallows", vida = 600, vidaPorJugador = 0.6,
		forma = "cangrejo", color = { 230, 110, 80 }, tamano = 14, botin = 300, arponSugerido = 3,
		tesoros = { cada = 12, max = 4, valor = 25, vida = 10 },
		ataques = {
			ataque("golpe", "area", 2.2, 0.5, 1.6, 14, 0.13),
			ataque("embestida", "embestida", 2.0, 0.6, 1.6, 8, 0.13),
			ataque("lluvia", "lluvia", 2.4, 0.6, 1.8, 10, 0.13, 3),
		},
	}),
	jefe({
		id = "anguila", nombre = "Veil Maw", zona = "twilight", vida = 3400, vidaPorJugador = 0.6,
		forma = "anguila", color = { 90, 120, 220 }, tamano = 20, botin = 12000, arponSugerido = 8,
		tesoros = { cada = 12, max = 4, valor = 150, vida = 10 },
		ataques = {
			ataque("embestida", "embestida", 1.9, 0.6, 1.4, 9, 0.13),
			ataque("pulso", "pulso", 2.2, 0.6, 1.4, 22, 0.13),
			ataque("lluvia", "lluvia", 2.2, 0.6, 1.6, 10, 0.13, 3),
		},
	}),
	jefe({
		id = "pulpo", nombre = "The Hollow", zona = "midnight", vida = 46000, vidaPorJugador = 0.6,
		forma = "pulpo", color = { 120, 70, 200 }, tamano = 30, botin = 200000, arponSugerido = 14,
		tesoros = { cada = 12, max = 4, valor = 900, vida = 10 },
		ataques = {
			ataque("golpe", "area", 1.9, 0.5, 1.2, 15, 0.07),
			ataque("embestida", "embestida", 1.8, 0.6, 1.2, 10, 0.07),
			ataque("pulso", "pulso", 2.0, 0.6, 1.3, 24, 0.07),
			ataque("lluvia", "lluvia", 2.0, 0.6, 1.4, 11, 0.07, 4),
		},
	}),
})

local porId = {}
for _, j in Jefes.LISTA do
	porId[j.id] = j
end
Jefes.porId = table.freeze(porId)

-- Vida maxima con n jugadores peleando (n >= 1).
function Jefes.vidaMax(def, n)
	n = if type(n) == "number" and n >= 1 then math.floor(n) else 1
	return def.vida * (1 + def.vidaPorJugador * (n - 1))
end

return table.freeze(Jefes)
