--!nonstrict
-- Las criaturas (datos): mas raras y valiosas cuanto mas hondo. rareza 1..4 (Common..Epic);
-- dificultad = s de captura con la red base; nivelRed = nivel de red que hace falta; radio, tamano y
-- velocidad en studs. modelo.malla = id de malla (vacio = se arma con piezas).
local Criaturas = {}

Criaturas.RAREZAS = table.freeze({ "Common", "Uncommon", "Rare", "Epic" })

local function criatura(id, nombre, zona, rareza, peso, valor, dificultad, nivelRed, forma, color, tamano, velocidad)
	return table.freeze({
		id = id, nombre = nombre, zona = zona, rareza = rareza, peso = peso, valor = valor,
		dificultad = dificultad, nivelRed = nivelRed, radio = math.max(3, tamano), forma = forma,
		color = table.freeze(color), tamano = tamano, velocidad = velocidad,
		modelo = table.freeze({ malla = "", textura = "", escala = 1 }),
	})
end

Criaturas.LISTA = table.freeze({
	-- zona 1 (Shallows)
	criatura("glimmerfish", "Glimmerfish", "shallows", 1, 6, 6, 1.5, 1, "pez", { 120, 230, 220 }, 2, 4),
	criatura("bubblejelly", "Bubble Jelly", "shallows", 2, 3, 14, 2.5, 1, "medusa", { 170, 240, 255 }, 2.5, 2),
	criatura("lanternray", "Lantern Ray", "shallows", 3, 1, 32, 3.5, 2, "raya", { 255, 224, 138 }, 4, 3),
	-- zona 2 (Twilight)
	criatura("dusksquid", "Dusk Squid", "twilight", 1, 6, 50, 2, 2, "calamar", { 110, 150, 230 }, 3, 4),
	criatura("echoeel", "Echo Eel", "twilight", 2, 4, 95, 3, 3, "anguila", { 123, 169, 244 }, 4, 5),
	criatura("prismjelly", "Prism Jelly", "twilight", 3, 2, 190, 4, 4, "medusa", { 200, 170, 255 }, 3.5, 2),
	criatura("moonscale", "Moonscale", "twilight", 4, 1, 385, 5, 5, "pez", { 230, 240, 255 }, 4.5, 5),
	-- zona 3 (Midnight)
	criatura("gloomangler", "Gloom Angler", "midnight", 1, 6, 375, 2.5, 4, "pez", { 151, 123, 244 }, 3.5, 3),
	criatura("voideel", "Void Eel", "midnight", 2, 4, 750, 3.5, 5, "anguila", { 110, 80, 200 }, 5, 5),
	criatura("starmaw", "Starmaw", "midnight", 3, 2, 1500, 4.5, 6, "pez", { 255, 120, 160 }, 5, 4),
	criatura("abyssseraph", "Abyss Seraph", "midnight", 4, 1, 3000, 6, 7, "raya", { 255, 224, 138 }, 6, 4),
})

local porId = {}
for _, c in Criaturas.LISTA do
	porId[c.id] = c
end
Criaturas.porId = table.freeze(porId)

return table.freeze(Criaturas)
