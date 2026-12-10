--!nonstrict
-- El pueblo de pescadores sobre pilotes: cubierta, rampas al agua, muelle de aparicion, los 5 puestos y la tabla de records.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Piezas = require("./Piezas")
local PuebloDecor = require("./PuebloDecor")

local Pueblo = {}

local INT, EXT = 100, 160 -- la cubierta es un marco entre estos dos bordes
local FONDO = Mapa.Y_SUPERFICIE - 12 -- bajo la capa de agua del pueblo
local MADERA = Color3.fromRGB(201, 166, 107)
local PILOTE = Color3.fromRGB(122, 90, 58)
local METAL = Color3.fromRGB(74, 106, 138)
local OSCURO = Color3.fromRGB(40, 56, 74)
local TEXTO = Color3.fromRGB(232, 245, 251)

-- Toldo de cada puesto (DISENO.md) y su ancla de ProximityPrompt.
local TOLDO = {
	mercado = Color3.fromRGB(255, 211, 110),
	taller = Color3.fromRGB(110, 231, 255),
	forja = Color3.fromRGB(255, 154, 107),
	hangar = Color3.fromRGB(151, 123, 244),
	records = Color3.fromRGB(232, 245, 251),
}

local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
local NEON = Enum.Material.Neon

-- Iconos grandes y simples, sobre el toldo: se reconocen de lejos (C45). `c` es el centro.
local ICONOS = {
	mercado = function(m, c, k) -- moneda
		Piezas.nueva(m, { nombre = "Icono", forma = CIL, tam = Vector3.new(0.7, 5, 5), color = k, material = NEON,
			cf = CFrame.new(c) * CFrame.Angles(0, math.pi / 2, 0) })
	end,
	taller = function(m, c, k) -- tanque y llave
		Piezas.nueva(m, { nombre = "Icono", forma = CIL, tam = Vector3.new(5.5, 2.4, 2.4), color = k, material = NEON,
			cf = CFrame.new(c) * CFrame.Angles(0, 0, math.pi / 2) })
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(0.7, 5, 0.7), color = TEXTO, material = NEON,
			cf = CFrame.new(c + Vector3.new(2.2, 0, 0)) * CFrame.Angles(0, 0, math.rad(35)) })
	end,
	forja = function(m, c, k) -- yunque
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(5, 1.2, 2.2), color = k, material = NEON, cf = CFrame.new(c + Vector3.new(0, 1, 0)) })
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(2.4, 1.8, 1.8), color = k, material = NEON, cf = CFrame.new(c + Vector3.new(0, -0.5, 0)) })
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(3.6, 0.8, 2.6), color = k, material = NEON, cf = CFrame.new(c + Vector3.new(0, -1.6, 0)) })
	end,
	hangar = function(m, c, k) -- dron
		Piezas.nueva(m, { nombre = "Icono", forma = BOLA, tam = Vector3.new(3.4, 3.4, 3.4), color = k, material = NEON, cf = CFrame.new(c) })
		Piezas.nueva(m, { nombre = "Icono", forma = CIL, tam = Vector3.new(0.4, 6, 6), color = TEXTO, material = NEON, transp = 0.3,
			cf = CFrame.new(c) * CFrame.Angles(0, 0, math.pi / 2) })
	end,
	records = function(m, c, k) -- copa
		Piezas.nueva(m, { nombre = "Icono", forma = CIL, tam = Vector3.new(3.4, 3.6, 3.6), color = Color3.fromRGB(255, 224, 138), material = NEON,
			cf = CFrame.new(c + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2) })
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(0.8, 2, 0.8), color = Color3.fromRGB(255, 224, 138), material = NEON, cf = CFrame.new(c + Vector3.new(0, -1.6, 0)) })
		Piezas.nueva(m, { nombre = "Icono", tam = Vector3.new(3, 0.6, 3), color = k, material = NEON, cf = CFrame.new(c + Vector3.new(0, -2.8, 0)) })
	end,
}

local TIENDAS = { mercado = "tienda-mercado", taller = "tienda-taller", forja = "tienda-forja", hangar = "tienda-hangar" }

-- Puesto abierto de records (sin casa): postes y toldo plano.
local function toldoAbierto(toldo)
	return function(_, cf, m)
		for _, dx in { -6, 6 } do
			for _, dz in { -6, 6 } do
				Piezas.nueva(m, { nombre = "Poste", tam = Vector3.new(0.8, 9, 0.8), color = METAL, colision = true, cf = cf * CFrame.new(dx, 4.5, dz) })
			end
		end
		Piezas.nueva(m, { nombre = "Toldo", tam = Vector3.new(16, 0.8, 16), color = toldo, colision = true, cf = cf * CFrame.new(0, 9.4, 0) })
	end
end

local function puesto(carpeta, id, def)
	local pos = Vector3.new(def.pos.x, Mapa.CUBIERTA, def.pos.z)
	local modelo = Instance.new("Model")
	modelo.Name = id
	local base = Piezas.nueva(modelo, { nombre = "Base", tam = Vector3.new(14, 0.5, 14), color = OSCURO, colision = true,
		material = Enum.Material.WoodPlanks, cf = CFrame.new(pos + Vector3.new(0, 0.25, 0)) })
	-- la casa mira al centro del pozo (de frente, hacia -Z)
	local cf = CFrame.lookAt(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, Mapa.CUBIERTA + 0.5, 0))
	local nombre = TIENDAS[id]
	local alto = 15
	if nombre then
		local casa = Piezas.colocar(nombre, { cf = cf, lado = 18, padre = modelo, apoyar = true, colision = true, respaldo = PuebloDecor.casita(TOLDO[id]) })
		alto = casa and casa:IsA("MeshPart") and 24 or 15
	else
		Piezas.modelo(cf, function(m)
			toldoAbierto(TOLDO[id])(nil, cf, m)
		end).Parent = modelo
	end
	ICONOS[id](modelo, pos + Vector3.new(0, alto, 0), TOLDO[id])
	local rotulo = Piezas.nueva(modelo, { nombre = "Rotulo", tam = Vector3.new(1, 1, 1), color = OSCURO, transp = 1,
		cf = CFrame.new(pos + Vector3.new(0, alto + 8.5, 0)) })
	Piezas.tablon(rotulo, string.upper(def.nombre), TOLDO[id], 20, 5, 0)
	modelo.PrimaryPart = base
	modelo:SetAttribute("Puesto", id)
	if id ~= "records" then -- records no es una hoja: es la tabla del mundo
		local p = Instance.new("ProximityPrompt")
		p.ActionText = "Open"
		p.ObjectText = def.nombre
		p.MaxActivationDistance = Mapa.RADIO_PUESTO
		p.RequiresLineOfSight = false
		p.HoldDuration = 0
		p.Parent = base
	end
	modelo.Parent = carpeta
	return modelo
end

-- Tabla de records: una SurfaceGui con 8 filas fijas (Records.actualizar solo cambia sus textos).
local function tabla(carpeta)
	local c = Mapa.PUESTOS.records.pos
	local centro = Vector3.new(c.x, Mapa.CUBIERTA + 8, c.z - 18)
	local parte = Piezas.nueva(carpeta, { nombre = "Tabla", tam = Vector3.new(22, 13, 1), color = OSCURO, colision = true,
		cf = CFrame.lookAt(centro, centro + Vector3.new(0, 0, 1)) })
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Tabla"
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = parte
	local function etiqueta(nombre, x, ancho, alineacion, alto, y, texto, color)
		local t = Instance.new("TextLabel")
		t.Name = nombre
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(x, y)
		t.Size = UDim2.fromScale(ancho, alto)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextXAlignment = alineacion
		t.Text = texto
		t.TextColor3 = color
		t.Parent = gui
	end
	etiqueta("Titulo", 0.04, 0.92, Enum.TextXAlignment.Left, 0.12, 0.02, "Records", TEXTO)
	etiqueta("ColMetros", 0.50, 0.28, Enum.TextXAlignment.Right, 0.07, 0.15, "Deepest", Color3.fromRGB(163, 188, 203))
	etiqueta("ColJefes", 0.80, 0.16, Enum.TextXAlignment.Center, 0.07, 0.15, "Bosses", Color3.fromRGB(163, 188, 203))
	for i = 1, 8 do
		local y = 0.23 + (i - 1) * 0.095
		etiqueta("Nombre" .. i, 0.04, 0.44, Enum.TextXAlignment.Left, 0.08, y, "", TEXTO)
		etiqueta("Metros" .. i, 0.50, 0.28, Enum.TextXAlignment.Right, 0.08, y, "", Color3.fromRGB(123, 244, 244))
		etiqueta("Jefes" .. i, 0.80, 0.16, Enum.TextXAlignment.Center, 0.08, y, "", Color3.fromRGB(255, 224, 138))
	end
	return parte
end

-- Rampa inclinada (una losa girada, sin depender de la orientacion de las cunas) que sube del agua a la cubierta.
local function rampa(carpeta, dir)
	local corrida, subida = 14, 7
	local largo = math.sqrt(corrida * corrida + subida * subida)
	local centro = Vector3.new(dir.X * (INT - corrida / 2), Mapa.CUBIERTA - subida / 2 - 0.5, dir.Z * (INT - corrida / 2))
	Piezas.nueva(carpeta, { nombre = "Rampa", tam = Vector3.new(48, 1, largo), color = MADERA, colision = true,
		material = Enum.Material.WoodPlanks,
		cf = CFrame.lookAt(centro, centro + dir) * CFrame.Angles(math.atan2(subida, corrida), 0, 0) })
end

local function plataformas(carpeta)
	local lados = {
		{ -EXT, EXT, -EXT, -INT }, { -EXT, EXT, INT, EXT }, { INT, EXT, -INT, INT }, { -EXT, -INT, -INT, INT },
	}
	for _, l in lados do
		local x0, x1, z0, z1 = l[1], l[2], l[3], l[4]
		local cx, cz, sx, sz = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
		-- flotador de metal bajo el agua (nadie se mete debajo) y cubierta de madera encima
		Piezas.nueva(carpeta, { nombre = "Flotador", tam = Vector3.new(sx, 11, sz), color = PILOTE, colision = true, transp = 1,
			cf = CFrame.new(cx, FONDO + 5.5, cz) })
		Piezas.nueva(carpeta, { nombre = "Cubierta", tam = Vector3.new(sx, 2, sz), color = MADERA, colision = true, material = Enum.Material.WoodPlanks,
			cf = CFrame.new(cx, Mapa.CUBIERTA - 1, cz) })
	end
	PuebloDecor.pilotes(carpeta, INT, EXT, FONDO, PILOTE)
	for _, d in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0) } do
		rampa(carpeta, d)
	end
end

local function muelle(carpeta)
	local s = Instance.new("SpawnLocation")
	s.Name = "Muelle"
	s.Anchored = true
	s.Neutral = true
	s.Duration = 0
	s.Size = Vector3.new(12, 1, 12)
	s.CFrame = CFrame.new(Mapa.SPAWN.x, Mapa.CUBIERTA + 0.5, Mapa.SPAWN.z)
	s.Color = METAL
	s.Transparency = 0.4
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = carpeta
end

-- Arma todo y devuelve { [idPuesto] = Model }. `carpetas` = { [nombre] = Folder } de Mapa.CARPETAS.
function Pueblo.construir(carpetas, base)
	plataformas(base)
	muelle(base)
	PuebloDecor.construir(base, INT, EXT)
	local puestos = {}
	for id, def in Mapa.PUESTOS do
		puestos[id] = puesto(carpetas[Mapa.CARPETAS.puestos], id, def)
	end
	tabla(carpetas[Mapa.CARPETAS.records])
	return puestos
end

return table.freeze(Pueblo)
