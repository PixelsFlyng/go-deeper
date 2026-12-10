--!nonstrict
-- Colores derivados del matiz (puro, sin Color3): Tema los convierte.
-- El acento sale de un solo matiz H (0 a 360) por zona; la zona 1 es cian (H = 180) y cada zona suma 37.
local Paleta = {}

local function matiz(h)
	if type(h) ~= "number" or h ~= h or h == math.huge or h == -math.huge then
		h = 180
	end
	return (h % 360) / 360
end

-- Acento: fromHSV(H/360, 0.55, 1.0).
function Paleta.acento(h)
	return { h = matiz(h), s = 0.55, v = 1 }
end

-- Brillos, particulas y luces (nunca texto): mas saturado y un poco mas oscuro.
function Paleta.acentoFuerte(h)
	return { h = matiz(h), s = 0.76, v = 0.94 }
end

-- Estados en hex. Modo daltonico: azul / naranja / magenta en vez de verde / amarillo / rojo.
function Paleta.estados(daltonico)
	if daltonico then
		return { ok = "#7DB8FF", aviso = "#FFB04D", peligro = "#FF7FD4" }
	end
	return { ok = "#6EF0B0", aviso = "#FFD36E", peligro = "#FF8A98" }
end

-- Matiz de la zona z (1 = cian).
function Paleta.matizZona(z)
	return (180 + 37 * ((z or 1) - 1)) % 360
end

return table.freeze(Paleta)
