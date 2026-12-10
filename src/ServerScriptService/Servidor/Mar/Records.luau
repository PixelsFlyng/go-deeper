--!nonstrict
-- Tabla de records del pueblo: hasta 8 filas con nombre de Roblox, metros y jefes vencidos. Solo texto de Roblox y numeros (S6).
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")

local Records = {}

local FILAS = 8
local ultimo = "" -- firma de lo ultimo dibujado: sin cambios no se toca la interfaz
local gui

local function tabla()
	if gui and gui.Parent then
		return gui
	end
	local mar = workspace:FindFirstChild(Mapa.CARPETAS.raiz)
	local carpeta = mar and mar:FindFirstChild(Mapa.CARPETAS.records)
	local parte = carpeta and carpeta:FindFirstChild("Tabla")
	gui = parte and parte:FindFirstChildOfClass("SurfaceGui")
	return gui
end

local function contar(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- `regs`: los registros de los jugadores (lista o mapa).
function Records.actualizar(regs)
	local g = tabla()
	if not g then
		return
	end
	local filas = {}
	for _, reg in regs do
		local jugador = reg.jugador
		local ok, estado = pcall(function()
			return reg.partida and reg.partida:estado()
		end)
		if jugador and jugador.Parent and ok and estado then
			table.insert(filas, { nombre = string.sub(jugador.DisplayName, 1, (utf8.offset(jugador.DisplayName, 19) or (#jugador.DisplayName + 1)) - 1), metros = estado.record or 0, jefes = contar(estado.jefes or {}) })
		end
	end
	table.sort(filas, function(a, b)
		if a.metros ~= b.metros then
			return a.metros > b.metros
		end
		return a.nombre < b.nombre
	end)
	local firma = {}
	for i = 1, math.min(#filas, FILAS) do
		local f = filas[i]
		firma[i] = f.nombre .. "|" .. f.metros .. "|" .. f.jefes
	end
	local texto = table.concat(firma, ";")
	if texto == ultimo then
		return
	end
	ultimo = texto
	for i = 1, FILAS do
		local f = filas[i]
		g["Nombre" .. i].Text = if f then `{i}. {f.nombre}` else ""
		g["Metros" .. i].Text = if f then `{f.metros} m` else ""
		g["Jefes" .. i].Text = if f then string.rep("●", f.jefes) .. string.rep("○", math.max(0, 3 - f.jefes)) else ""
	end
end

return table.freeze(Records)
