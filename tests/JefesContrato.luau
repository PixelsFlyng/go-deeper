--!nonstrict
-- Los jefes del contrato (PLAN v3, "Contratos comunes") para los tests: timings fijos que M3 escribe en Datos/Jefes.

local function ataque(id, tipo, aviso, duracion, pausa, radio, cantidad)
	return { id = id, tipo = tipo, aviso = aviso, duracion = duracion, pausa = pausa, radio = radio, danio = 0.15, cantidad = cantidad }
end
local function jefe(id, vida, tamano, ataques)
	return {
		id = id, vida = vida, vidaPorJugador = 0.5, botin = 1, tamano = tamano,
		tesoros = { cada = 12, max = 3, valor = 10, vida = 10 }, ataques = ataques,
	}
end
local CONTRATO = {
	cangrejo = jefe("cangrejo", 100, 14, {
		ataque("golpe", "area", 2.2, 0.5, 1.6, 14, 1),
		ataque("embestida", "embestida", 2.0, 0.6, 1.6, 8, 1),
		ataque("lluvia", "lluvia", 2.4, 0.6, 1.8, 10, 3),
	}),
	anguila = jefe("anguila", 400, 20, {
		ataque("embestida", "embestida", 1.9, 0.6, 1.4, 9, 1),
		ataque("pulso", "pulso", 2.2, 0.6, 1.4, 22, 1),
		ataque("lluvia", "lluvia", 2.2, 0.6, 1.6, 10, 3),
	}),
	pulpo = jefe("pulpo", 1000, 30, {
		ataque("golpe", "area", 1.9, 0.5, 1.2, 15, 1),
		ataque("embestida", "embestida", 1.8, 0.6, 1.2, 10, 1),
		ataque("pulso", "pulso", 2.0, 0.6, 1.3, 24, 1),
		ataque("lluvia", "lluvia", 2.0, 0.6, 1.4, 11, 4),
	}),
}

return { CONTRATO = CONTRATO, jefe = jefe }
