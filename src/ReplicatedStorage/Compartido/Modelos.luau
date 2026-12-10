--!nonstrict
-- Catalogo de modelos 3D (puro): nombre -> { lote, grupo, lado }. lado = studs del lado mayor.
-- Criaturas y jefes salen de los datos (lado = tamano). grupo = el nombre sin su sufijo ("casa-1" -> "casa").
local Criaturas = require("./Buceo/Datos/Criaturas")
local Jefes = require("./Buceo/Datos/Jefes")

local Modelos = {}

Modelos.LOTES = table.freeze({ "criaturas", "combate", "pueblo", "fondo", "horizonte" })
-- Giro (grados) que se aplica a todas las mallas si el importador las deja mal orientadas.
Modelos.GIRO_BASE = table.freeze({ x = 0, y = 0, z = 0 })

local catalogo = {}

local function grupoDe(nombre)
	return string.match(nombre, "^([a-z]+)") or nombre
end

local function agregar(nombre, lote, lado)
	catalogo[nombre] = table.freeze({ lote = lote, grupo = grupoDe(nombre), lado = lado })
end

local function serie(prefijo, n, lote, lado)
	for i = 1, n do
		agregar(prefijo .. i, lote, lado)
	end
end

for _, c in Criaturas.LISTA do
	agregar("criatura-" .. c.id, "criaturas", c.tamano)
end
for _, j in Jefes.LISTA do
	agregar("jefe-" .. j.id, "combate", j.tamano)
end

agregar("submarino", "combate", 4)
agregar("torpedo", "combate", 1.6)
agregar("arpon", "combate", 3)
agregar("tesoro-cofre", "combate", 4)
agregar("tesoro-gema", "combate", 3)
agregar("compuerta-panel", "combate", 40)
agregar("compuerta-trozo", "combate", 6)

serie("casa-", 4, "pueblo", 16)
for _, t in { "mercado", "taller", "forja", "hangar" } do
	agregar("tienda-" .. t, "pueblo", 18)
end
agregar("bote-1", "pueblo", 14)
agregar("bote-2", "pueblo", 18)
agregar("bote-3", "pueblo", 24)
agregar("farol", "pueblo", 6)
agregar("barril", "pueblo", 3)
agregar("cajon", "pueblo", 3)
agregar("red-colgada", "pueblo", 6)
agregar("boya", "pueblo", 3)
serie("poblador-", 3, "pueblo", 5)

serie("roca-", 3, "fondo", 14)
serie("alga-", 2, "fondo", 10)
serie("coral-", 3, "fondo", 6)
agregar("ancla", "fondo", 8)
agregar("naufragio", "fondo", 40)
agregar("cristal", "fondo", 6)

agregar("isla-1", "horizonte", 160)
agregar("isla-2", "horizonte", 120)
agregar("acantilado", "horizonte", 300)
agregar("faro", "horizonte", 30)

Modelos.CATALOGO = table.freeze(catalogo)

function Modelos.valido(nombre)
	return type(nombre) == "string" and #nombre >= 1 and #nombre <= 40 and string.match(nombre, "^[a-z0-9%-]+$") ~= nil
end

-- Factor para que el lado mayor de `tam` ({x, y, z}) mida `lado`. Con datos raros, 1.
function Modelos.escala(tam, lado)
	if type(tam) ~= "table" or type(lado) ~= "number" then
		return 1
	end
	local x, y, z = tam.x, tam.y, tam.z
	if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return 1
	end
	local mayor = math.max(x, y, z)
	-- NaN no es igual a si mismo; inf - inf da NaN.
	if mayor ~= mayor or mayor <= 0 or mayor - mayor ~= 0 or lado ~= lado or lado <= 0 or lado - lado ~= 0 then
		return 1
	end
	return lado / mayor
end

-- Nombres del catalogo (de un lote, o todos), ordenados.
function Modelos.nombres(lote)
	local lista = {}
	for nombre, e in catalogo do
		if lote == nil or e.lote == lote then
			lista[#lista + 1] = nombre
		end
	end
	table.sort(lista)
	return lista
end

return table.freeze(Modelos)
