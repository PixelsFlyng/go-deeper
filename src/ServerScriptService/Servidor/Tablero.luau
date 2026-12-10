--!nonstrict
-- Tabla de lideres de Roblox (leaderstats): record de profundidad en metros y jefes vencidos. Se escribe solo si cambia.
local Tablero = {}

local TOPE = 1e6

local function entero(v): number
	if type(v) ~= "number" or v ~= v then
		return 0
	end
	return math.clamp(math.floor(v), 0, TOPE)
end

function Tablero.crear(jugador)
	local carpeta = Instance.new("Folder")
	carpeta.Name = "leaderstats"
	for _, nombre in { "Depth", "Bosses" } do
		local valor = Instance.new("IntValue")
		valor.Name = nombre
		valor.Value = 0
		valor.Parent = carpeta
	end
	carpeta.Parent = jugador
end

local function fijar(carpeta, nombre, v)
	local valor = carpeta:FindFirstChild(nombre)
	if valor and valor.Value ~= v then
		valor.Value = v
	end
end

function Tablero.actualizar(jugador, estado)
	local carpeta = jugador:FindFirstChild("leaderstats")
	if carpeta == nil or estado == nil then
		return
	end
	local jefes = 0
	for _, vencido in estado.jefes or {} do
		if vencido == true then
			jefes += 1
		end
	end
	fijar(carpeta, "Depth", entero(estado.record))
	fijar(carpeta, "Bosses", jefes)
end

return Tablero
