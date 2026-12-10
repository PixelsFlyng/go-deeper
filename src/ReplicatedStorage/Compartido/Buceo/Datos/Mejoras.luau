--!nonstrict
-- Las mejoras (datos). Costo del nivel n+1 = floor(costo.base * costo.factor ^ n). El numero que mueve
-- cada una = (efecto.base + efecto.porNivel * n) * efecto.crece ^ n (Mejoras.efecto; para el dron, n
-- cuenta desde el nivel 1: el id sigue siendo `dron`, solo cambia el nombre). El modelo en el personaje cambia de escalon cada visual.cada niveles.
local Mejoras = {}

local function visual(colores)
	for i, c in colores do
		colores[i] = table.freeze(c)
	end
	return table.freeze({ cada = 3, colores = table.freeze(colores), escala = table.freeze({ 1, 1.15, 1.3, 1.5 }) })
end

local function mejora(id, nombre, puesto, max, base, factor, efBase, porNivel, crece, colores, descripcion)
	return table.freeze({
		id = id, nombre = nombre, puesto = puesto, max = max,
		costo = table.freeze({ base = base, factor = factor }),
		efecto = table.freeze({ base = efBase, porNivel = porNivel, crece = crece }),
		visual = visual(colores), descripcion = descripcion,
	})
end

Mejoras.LISTA = table.freeze({
	-- oxigenoMax (s de aire a ritmo de superficie)
	mejora("tanque", "Tank", "taller", 40, 15, 1.2, 120, 12, 1,
		{ { 150, 155, 160 }, { 74, 120, 190 }, { 184, 115, 51 }, { 123, 244, 244 } }, "more air"),
	-- velocidad (studs/s)
	mejora("aletas", "Fins", "taller", 30, 20, 1.27, 16, 0.8, 1,
		{ { 150, 155, 160 }, { 47, 184, 196 }, { 110, 231, 255 }, { 123, 244, 244 } }, "swim faster"),
	-- capacidad (lugares)
	mejora("mochila", "Pack", "taller", 40, 18, 1.24, 14, 6, 1,
		{ { 120, 100, 80 }, { 150, 115, 75 }, { 170, 125, 65 }, { 255, 224, 138 } }, "carry more"),
	-- alcanceLuz (studs)
	mejora("linterna", "Lantern", "taller", 30, 30, 1.27, 18, 2.7, 1,
		{ { 255, 255, 255 }, { 255, 224, 138 }, { 255, 230, 160 }, { 255, 240, 190 } }, "see farther"),
	-- danio por arponazo
	mejora("arpon", "Harpoon", "forja", 40, 25, 1.25, 10, 1, 1.06,
		{ { 110, 110, 115 }, { 150, 150, 160 }, { 200, 200, 215 }, { 123, 244, 244 } }, "hits harder"),
	-- tiempoRed = 1 / (1 + porNivel * nivel); nivelRed sale de Ritmo.RED
	mejora("red", "Net", "forja", 30, 20, 1.27, 0, 0.09, 1,
		{ { 200, 190, 160 }, { 220, 210, 170 }, { 110, 231, 255 }, { 123, 244, 244 } }, "catches faster and rarer"),
	-- danioTorpedo (por torpedo; Mejoras.efecto con n = nivel - 1); nivel 0 = sin submarino
	mejora("dron", "Mini Sub", "hangar", 25, 150, 1.3, 5, 1.25, 1.08,
		{ { 240, 240, 240 }, { 200, 220, 240 }, { 255, 224, 138 }, { 123, 244, 244 } },
		"follows you, grabs light and fires torpedoes in boss fights"),
})

local porId = {}
for _, m in Mejoras.LISTA do
	porId[m.id] = m
end
Mejoras.porId = table.freeze(porId)

-- El numero que da esa mejora en ese nivel (sin pases ni boosts).
function Mejoras.efecto(id, nivel)
	local e = porId[id].efecto
	return (e.base + e.porNivel * nivel) * e.crece ^ nivel
end

-- Lo que cuesta pasar de nivelActual a nivelActual + 1; nil si ya esta al maximo o los datos no sirven.
function Mejoras.costo(id, nivelActual)
	local m = if type(id) == "string" then porId[id] else nil
	if m == nil then
		return nil
	end
	local n = if nivelActual == nil then 0 else nivelActual
	if type(n) ~= "number" or n ~= n or n < 0 or n % 1 ~= 0 or n >= m.max then
		return nil
	end
	return math.floor(m.costo.base * m.costo.factor ^ n)
end

return table.freeze(Mejoras)
