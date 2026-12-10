--!nonstrict
-- La vida del pueblo de pescadores: pilotes, casitas, un muelle con botes que se mecen, faroles, redes, barriles,
-- cajones, pobladores quietos, boyas y carteles "DIVE" alrededor del agujero. Todo sin colision (salvo casas y muelle).
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Piezas = require("./Piezas")

local PuebloDecor = {}

local RGB = Color3.fromRGB
local CIL, BOLA, NEON = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.Material.Neon
local PARED, MADERA, OSCURO = RGB(176, 132, 84), RGB(201, 166, 107), RGB(40, 56, 74)
local TECHOS = { RGB(255, 211, 110), RGB(110, 231, 255), RGB(255, 154, 107), RGB(151, 123, 244) }
local MAX_FAROLES_CON_LUZ = 10
local CENTRO = Vector3.new(0, Mapa.CUBIERTA, 0)

-- Casita de respaldo: paredes de madera, techo a dos aguas del color dado, puerta y ventanas encendidas.
function PuebloDecor.casita(techo)
	return function(_, cf, m)
		Piezas.nueva(m, { nombre = "Pared", tam = Vector3.new(14, 9, 12), color = PARED, material = Enum.Material.Wood, colision = true,
			cf = cf * CFrame.new(0, 4.5, 0) })
		Piezas.techo(m, cf * CFrame.new(0, 9, 0), 17, 14, 4.5, techo)
		Piezas.nueva(m, { nombre = "Puerta", tam = Vector3.new(3.2, 6, 0.4), color = OSCURO, cf = cf * CFrame.new(0, 3, -6.1) })
		for _, dx in { -4.6, 4.6 } do
			Piezas.nueva(m, { nombre = "Ventana", tam = Vector3.new(2.6, 2.6, 0.4), color = RGB(255, 196, 107), material = NEON,
				cf = cf * CFrame.new(dx, 5.2, -6.1) })
		end
	end
end

-- Los respaldos del resto (la base apoya en `cf`).
local function pieza(m, tam, cf, color, forma, mat)
	Piezas.nueva(m, { nombre = "Pieza", tam = tam, cf = cf, color = color, forma = forma, material = mat })
end

local RESPALDO = {
	farol = function(l, cf, m)
		pieza(m, Vector3.new(0.6, l * 0.8, 0.6), cf * CFrame.new(0, l * 0.4, 0), RGB(74, 106, 138))
		pieza(m, Vector3.new(1.6, 1.8, 1.6), cf * CFrame.new(0, l * 0.8 + 0.6, 0), RGB(255, 196, 107), nil, NEON)
		pieza(m, Vector3.new(2.2, 0.4, 2.2), cf * CFrame.new(0, l * 0.8 + 1.7, 0), RGB(40, 56, 74))
	end,
	barril = function(l, cf, m)
		pieza(m, Vector3.new(l, l * 0.8, l * 0.8), cf * CFrame.new(0, l * 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), RGB(122, 90, 58), CIL, Enum.Material.Wood)
	end,
	cajon = function(l, cf, m)
		pieza(m, Vector3.new(l, l * 0.8, l), cf * CFrame.new(0, l * 0.4, 0), RGB(168, 126, 80), nil, Enum.Material.WoodPlanks)
	end,
	["red-colgada"] = function(l, cf, m)
		pieza(m, Vector3.new(0.4, l, 0.4), cf * CFrame.new(-l * 0.5, l / 2, 0), RGB(122, 90, 58))
		pieza(m, Vector3.new(0.4, l, 0.4), cf * CFrame.new(l * 0.5, l / 2, 0), RGB(122, 90, 58))
		Piezas.nueva(m, { nombre = "Red", tam = Vector3.new(l, l * 0.7, 0.2), color = RGB(163, 188, 203), transp = 0.45,
			cf = cf * CFrame.new(0, l * 0.62, 0) * CFrame.Angles(0, 0, 0.05) })
	end,
	boya = function(l, cf, m)
		pieza(m, Vector3.new(l, l, l), cf * CFrame.new(0, l / 2, 0), RGB(255, 107, 125), BOLA)
		pieza(m, Vector3.new(l * 0.25, l * 0.6, l * 0.25), cf * CFrame.new(0, l * 1.1, 0), RGB(232, 245, 251))
	end,
	poblador = function(l, cf, m)
		local ropa = RGB(110, 150, 200)
		pieza(m, Vector3.new(l * 0.5, l * 0.5, l * 0.3), cf * CFrame.new(0, l * 0.45, 0), ropa)
		pieza(m, Vector3.new(l * 0.46, l * 0.4, l * 0.26), cf * CFrame.new(0, l * 0.1, 0), RGB(74, 90, 110))
		pieza(m, Vector3.new(l * 0.36, l * 0.36, l * 0.36), cf * CFrame.new(0, l * 0.88, 0), RGB(232, 190, 150), BOLA)
		pieza(m, Vector3.new(l * 0.42, l * 0.14, l * 0.42), cf * CFrame.new(0, l * 1.02, 0), RGB(255, 211, 110), CIL)
	end,
}

local function bote(color)
	return function(l, cf, m)
		pieza(m, Vector3.new(l * 0.38, l * 0.22, l), cf * CFrame.new(0, l * 0.11, 0), color, nil, Enum.Material.Wood)
		pieza(m, Vector3.new(l * 0.3, l * 0.1, l * 0.86), cf * CFrame.new(0, l * 0.24, 0), MADERA, nil, Enum.Material.WoodPlanks)
		pieza(m, Vector3.new(l * 0.12, l * 0.5, l * 0.12), cf * CFrame.new(0, l * 0.5, -l * 0.15), RGB(122, 90, 58))
	end
end

-- Pilotes de madera oscura que bajan de la cubierta a la arena, a lo largo de los bordes de cada lado.
function PuebloDecor.pilotes(carpeta, INT, EXT, fondo, color)
	local largo, y = 16, fondo - 4 + 8
	local function poste(x, z)
		Piezas.nueva(carpeta, { nombre = "Pilote", forma = CIL, tam = Vector3.new(largo, 1.8, 1.8), color = color, material = Enum.Material.Wood,
			cf = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2) })
	end
	for _, r in { INT, EXT } do
		for p = -r, r, 16 do
			poste(p, -r)
			poste(p, r)
			if p > -r and p < r then
				poste(-r, p)
				poste(r, p)
			end
		end
	end
end

local function sobreCubierta(x, z, mirando)
	local pos = Vector3.new(x, Mapa.CUBIERTA, z)
	return CFrame.lookAt(pos, Vector3.new(mirando.X, pos.Y, mirando.Z))
end

-- Muelle largo desde el borde norte (por donde se aparece), con pilotes y un farol al final.
local PIER_X, PIER_LARGO = -20, 100
local function muelle(base, EXT, fondo)
	local z0 = -EXT - PIER_LARGO / 2
	Piezas.nueva(base, { nombre = "Pasarela", tam = Vector3.new(14, 2, PIER_LARGO), color = MADERA, colision = true, material = Enum.Material.WoodPlanks,
		cf = CFrame.new(PIER_X, Mapa.CUBIERTA - 1, z0) })
	Piezas.nueva(base, { nombre = "PasarelaFlotador", tam = Vector3.new(14, 10, PIER_LARGO), color = OSCURO, colision = true, transp = 1,
		cf = CFrame.new(PIER_X, fondo + 5, z0) })
	for z = -EXT - PIER_LARGO, -EXT, 16 do
		for _, dx in { -6, 6 } do
			Piezas.nueva(base, { nombre = "Pilote", forma = CIL, tam = Vector3.new(16, 1.8, 1.8), color = RGB(122, 90, 58), material = Enum.Material.Wood,
				cf = CFrame.new(PIER_X + dx, fondo + 4, z) * CFrame.Angles(0, 0, math.pi / 2) })
		end
	end
end

local function casas(base)
	local sitios = { { -135, -135 }, { -135, 135 }, { 135, 135 }, { 60, -140 } }
	for i, s in sitios do
		local inst = Piezas.colocar("casa-" .. i, { cf = sobreCubierta(s[1], s[2], CENTRO), lado = 16, padre = base, apoyar = true, colision = true,
			respaldo = PuebloDecor.casita(TECHOS[i]) })
		if inst then
			inst.Name = "Casa" .. i
		end
	end
end

-- Pone cosas sueltas: lista de { x, z, giro } con su nombre de catalogo; las de "luz" llevan PointLight hasta el tope.
local function repartir(base, nombre, lado, puntos, luz)
	local luces = 0
	for _, p in puntos do
		local cf = CFrame.new(p[1], Mapa.CUBIERTA, p[2]) * CFrame.Angles(0, p[3] or 0, 0)
		local inst = Piezas.colocar(nombre, { cf = cf, lado = lado, padre = base, apoyar = true, respaldo = RESPALDO[nombre] })
		if inst and luz then
			if luces < luz then
				local pl = Instance.new("PointLight")
				pl.Color = RGB(255, 196, 107)
				pl.Range = 14
				pl.Brightness = 1.2
				pl.Shadows = false
				pl.Parent = if inst:IsA("Model") then inst:FindFirstChildWhichIsA("BasePart") else inst
			end
			luces += 1
		end
	end
	return luces
end

-- Botes amarrados junto al muelle (y dos en el costado este). El servidor solo los ubica y les pone el atributo
-- `Mece` (la fase); el vaiven de 2 grados cada 3 s lo hace cada cliente (K/Ambiente).
local function botes(base)
	local sitios = {
		{ "bote-1", 14, -38, -190, RGB(110, 231, 255) }, { "bote-2", 18, 0, -215, RGB(255, 154, 107) },
		{ "bote-3", 24, -40, -245, RGB(232, 245, 251) }, { "bote-1", 14, 180, -50, RGB(255, 211, 110) },
		{ "bote-2", 18, 184, 70, RGB(151, 123, 244) },
	}
	for i, s in sitios do
		local cf = CFrame.new(s[3], Mapa.Y_SUPERFICIE - 0.6, s[4]) * CFrame.Angles(0, i % 2 == 0 and 0 or math.pi, 0)
		local inst = Piezas.colocar(s[1], { cf = cf, lado = s[2], padre = base, apoyar = true, respaldo = bote(s[5]) })
		if inst then
			inst:SetAttribute("Mece", i * 1.7)
		end
	end
end

-- Boyas alrededor del agujero y carteles "DIVE" sobre su borde.
local function agujero(base)
	local puntos = {}
	for k = 0, 11 do
		local a = k / 12 * 2 * math.pi
		table.insert(puntos, { math.cos(a) * 92, math.sin(a) * 92, 0 })
	end
	for _, p in puntos do
		Piezas.colocar("boya", { cf = CFrame.new(p[1], Mapa.Y_SUPERFICIE - 0.4, p[2]), lado = 3, padre = base, apoyar = true, respaldo = RESPALDO.boya })
	end
	for _, s in { { 40, -102 }, { -40, 102 } } do
		Piezas.nueva(base, { nombre = "PosteDive", tam = Vector3.new(0.8, 8, 0.8), color = RGB(122, 90, 58), material = Enum.Material.Wood,
			cf = CFrame.new(s[1], Mapa.CUBIERTA + 4, s[2]) })
		local ancla = Piezas.nueva(base, { nombre = "CartelDive", tam = Vector3.new(1, 1, 1), color = OSCURO, transp = 1,
			cf = CFrame.new(s[1], Mapa.CUBIERTA + 11, s[2]) })
		Piezas.tablon(ancla, "DIVE", RGB(123, 244, 244), 14, 5, 0)
	end
end

-- Todo lo decorativo del pueblo, sobre la cubierta de INT a EXT.
function PuebloDecor.construir(base, INT, EXT)
	local fondo = Mapa.Y_SUPERFICIE - 12
	muelle(base, EXT, fondo)
	casas(base)
	local faroles = {
		{ -60, -150 }, { 60, -150 }, { -60, 150 }, { 60, 150 }, { 150, -60 }, { 150, 60 }, { -150, -60 }, { -150, 60 },
		{ -26, -200 }, { -14, -255 }, { 44, -110 }, { -44, 110 },
	}
	repartir(base, "farol", 6, faroles, MAX_FAROLES_CON_LUZ)
	repartir(base, "barril", 3, { { 12, -128, 0.3 }, { 15, -126, 1 }, { 132, 12, 0 }, { -132, 8, 0.7 }, { -12, 132, 0.4 }, { -26, -170, 0.5 } })
	repartir(base, "cajon", 3, { { -12, -128, 0.2 }, { -10, -125, 0.9 }, { 132, -10, 0.1 }, { -132, -12, 0.6 }, { 12, 132, 1.1 }, { -8, -185, 0.3 } })
	-- redes colgadas de postes junto a las casas, mirando al centro
	for _, p in { { -135, -118 }, { 135, 118 }, { -118, 135 }, { 77, -140 } } do
		local cf = sobreCubierta(p[1], p[2], CENTRO)
		Piezas.colocar("red-colgada", { cf = cf, lado = 6, padre = base, apoyar = true, respaldo = RESPALDO["red-colgada"] })
	end
	-- pobladores quietos mirando al agua
	for i, p in { { -90, -118 }, { 90, -142 }, { 140, 40 }, { -142, -40 }, { 40, 138 } } do
		Piezas.colocar("poblador-" .. ((i - 1) % 3 + 1), { cf = sobreCubierta(p[1], p[2], CENTRO), lado = 5, padre = base, apoyar = true,
			respaldo = RESPALDO.poblador })
	end
	botes(base)
	agujero(base)
end

return table.freeze(PuebloDecor)
