--!nonstrict
-- Formas 3D de criaturas y jefes: el modelo importado (Malla) o, de respaldo, pocas piezas low-poly de colores planos.
-- Cada forma mira hacia -Z (el frente de Roblox) y se arma en el origen; las piezas son locales y estan ancladas.
local Malla = require("@game/ReplicatedStorage/Vista/Malla")

local Formas = {}

local BLOQUE, BOLA, CIL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local NEON = Enum.Material.Neon

function Formas.color(c)
	return Color3.fromRGB(c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0)
end

local function constructor(modelo, s)
	local function parte(forma, tam, cf, color, material, transparencia)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Shape = forma
		p.Size = tam * s
		p.CFrame = CFrame.new(cf.Position * s) * cf.Rotation
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Transparency = transparencia or 0
		p.Parent = modelo
		return p
	end
	return parte
end

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

local function en(x, y, z)
	return CFrame.new(x, y, z)
end

-- Cada constructor: (parte, c = color del cuerpo, l = color del brillo).
local FORMA = {
	pez = function(parte, c, l)
		parte(BOLA, v(0.9, 0.9, 2.2), en(0, 0, 0), c)
		parte(BLOQUE, v(0.15, 1.0, 0.6), en(0, 0, 1.2) * CFrame.Angles(0.5, 0, 0), c)
		parte(BLOQUE, v(0.12, 0.6, 0.8), en(0, 0.6, 0.1), c)
		parte(BOLA, v(0.25, 0.25, 0.25), en(0.3, 0.15, -0.7), l, NEON)
		parte(BOLA, v(0.25, 0.25, 0.25), en(-0.3, 0.15, -0.7), l, NEON)
	end,
	medusa = function(parte, c, l)
		parte(BOLA, v(1.8, 1.3, 1.8), en(0, 0.3, 0), c, NEON, 0.2)
		for _, p in { { 0.5, 0 }, { -0.5, 0 }, { 0, 0.5 }, { 0, -0.5 } } do
			parte(BLOQUE, v(0.12, 1.6, 0.12), en(p[1], -0.9, p[2]), l, NEON)
		end
	end,
	calamar = function(parte, c, l)
		parte(BOLA, v(1.0, 1.0, 2.4), en(0, 0, 0.2), c)
		parte(BLOQUE, v(1.6, 0.12, 0.8), en(0, 0, 1.3), c)
		parte(BOLA, v(0.3, 0.3, 0.3), en(0.4, 0.2, -0.7), l, NEON)
		parte(BOLA, v(0.3, 0.3, 0.3), en(-0.4, 0.2, -0.7), l, NEON)
		for k = -2, 2 do
			parte(BLOQUE, v(0.14, 0.14, 1.4), en(k * 0.2, -0.2, -1.5), l, NEON)
		end
	end,
	anguila = function(parte, c, l)
		for i = 0, 5 do
			parte(BOLA, v(0.6 - i * 0.07, 0.6 - i * 0.07, 0.9), en(math.sin(i * 0.9) * 0.25, 0, i * 0.75 - 1.8), if i == 0 then l else c, if i == 0 then NEON else nil)
		end
		parte(BOLA, v(0.2, 0.2, 0.2), en(0.2, 0.15, -1.9), l, NEON)
	end,
	raya = function(parte, c, l)
		parte(BOLA, v(2.6, 0.3, 2.0), en(0, 0, 0), c)
		parte(BLOQUE, v(0.1, 0.1, 1.8), en(0, 0, 1.6), c)
		parte(BOLA, v(0.5, 0.15, 0.5), en(0, 0.18, -0.2), l, NEON)
	end,
	cangrejo = function(parte, c, l)
		parte(BOLA, v(2.4, 1.0, 1.9), en(0, 0, 0), c)
		for _, lado in { -1, 1 } do
			parte(BLOQUE, v(0.3, 0.3, 1.4), en(lado * 1.3, 0.1, -1.0), c)
			parte(BOLA, v(0.9, 0.6, 1.1), en(lado * 1.4, 0.1, -1.8), l, NEON)
			for k = 0, 1 do
				parte(BLOQUE, v(1.3, 0.12, 0.12), en(lado * 1.5, -0.2, 0.3 + k * 0.5), c)
			end
			parte(BOLA, v(0.25, 0.25, 0.25), en(lado * 0.4, 0.55, -0.8), l, NEON)
		end
	end,
	pulpo = function(parte, c, l)
		parte(BOLA, v(1.9, 2.1, 1.9), en(0, 0.9, 0), c)
		parte(BOLA, v(0.4, 0.4, 0.4), en(0.45, 1.0, -0.85), l, NEON)
		parte(BOLA, v(0.4, 0.4, 0.4), en(-0.45, 1.0, -0.85), l, NEON)
		for k = 0, 7 do
			local a = k * math.pi / 4
			parte(BLOQUE, v(0.3, 1.6, 0.3), en(math.cos(a) * 0.9, -0.6, math.sin(a) * 0.9) * CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3), if k % 2 == 0 then c else l)
		end
	end,
}

local function mezclar(c, k)
	return c:Lerp(Color3.new(1, 1, 1), k)
end

-- def: { id, forma, color, tamano } de una criatura o de un jefe (los jefes traen `ataques`). Devuelve un Model con
-- PrimaryPart = una esfera invisible (blanco de clic, CanQuery) un poco mas grande que la figura. El cuerpo es el modelo
-- del catalogo ("criatura-<id>" o "jefe-<id>", via Malla) o, si no esta importado, la forma de piezas de arriba.
function Formas.crear(def)
	local modelo = Instance.new("Model")
	modelo.Name = "Vista"
	local tam = def.tamano or 2
	local color = Formas.color(def.color or { 200, 200, 200 })
	local nombre = (if def.ataques then "jefe-" else "criatura-") .. tostring(def.id)
	local cuerpo = Malla.crear(nombre, {
		cframe = CFrame.new(),
		lado = tam,
		anclada = true,
		colision = false,
		padre = modelo,
		respaldo = function(lado)
			local m = Instance.new("Model")
			local f = FORMA[def.forma] or FORMA.pez
			f(constructor(m, lado / 2), color, mezclar(color, 0.55))
			m.Parent = modelo
			return m
		end,
	})
	if cuerpo then
		cuerpo.Name = "Cuerpo"
		if cuerpo.Parent ~= modelo then
			cuerpo.Parent = modelo
		end
	end
	local parte = constructor(modelo, tam / 2)
	local caja = parte(BOLA, v(2, 2, 2) * math.max(1.6, 4 / tam * 1.0), en(0, 0, 0), color, nil, 1)
	caja.Name = "Blanco"
	caja.CanQuery = true
	modelo.PrimaryPart = caja
	return modelo
end

return Formas
