--!nonstrict
-- Imprime el catalogo de modelos (una linea por modelo) para las herramientas de Python:
-- nombre|lote|grupo|lado|r,g,b|forma   (color y forma solo en criaturas y jefes)
local Modelos = require("../src/ReplicatedStorage/Compartido/Modelos")
local Criaturas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")
local Jefes = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")

local extra = {}
for _, c in Criaturas.LISTA do
	extra["criatura-" .. c.id] = c
end
for _, j in Jefes.LISTA do
	extra["jefe-" .. j.id] = j
end

for _, nombre in Modelos.nombres() do
	local e = Modelos.CATALOGO[nombre]
	local d = extra[nombre]
	local color = d and table.concat(d.color, ",") or ""
	local forma = d and d.forma or ""
	print(table.concat({ nombre, e.lote, e.grupo, tostring(e.lado), color, forma }, "|"))
end
