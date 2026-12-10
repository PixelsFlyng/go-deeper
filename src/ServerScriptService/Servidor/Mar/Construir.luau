--!nonstrict
-- Construye el mundo una sola vez, antes de que entre nadie: mar, pozo de roca, limites, pueblo, cielo, fondo, compuertas y rings.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Paleta = require("@game/ReplicatedStorage/Compartido/Paleta")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Piezas = require("./Piezas")
local Pueblo = require("./Pueblo")
local Cielo = require("./Cielo")
local Fondo = require("./Fondo")

local Construir = {}

local CAPA_PUEBLO = 12 -- hondura del agua bajo el pueblo
local LADO_COMPUERTA = 2 * Mapa.POZO_MEDIO
local METAL = Color3.fromRGB(74, 106, 138)
local PILARES = 6

-- Los bordes de Terrain van en multiplos de 4 (voxels de 4 studs).
local function ajustar(y)
	return math.floor(y / 4 + 0.5) * 4
end

local function llenar(terreno, x0, x1, y0, y1, z0, z1, material)
	terreno:FillBlock(CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, y1 - y0, z1 - z0), material)
end

-- Mar abierto de pocos metros sobre un piso de arena (hasta +-MAR_MEDIO) y, encima del piso, el pozo de buceo
-- con paredes y fondo de roca, un bloque por zona.
local function terreno()
	local t = workspace.Terrain
	local M = Mapa.POZO_MEDIO
	local P = M + Mapa.PARED
	local MAR = Mapa.MAR_MEDIO
	local tope = Mapa.Y_SUPERFICIE - CAPA_PUEBLO
	local fondo = ajustar(Mapa.yDeMetros(Zonas.LISTA[#Zonas.LISTA].hasta))
	llenar(t, -MAR, MAR, tope - 4, tope, -MAR, MAR, Enum.Material.Sand)
	-- El agua no pisa lo solido (shorelines): sin vaciar el pozo, esa arena lo tapaba a 3-4 m.
	llenar(t, -M, M, tope - 4, tope, -M, M, Enum.Material.Air)
	llenar(t, -MAR, MAR, tope, Mapa.Y_SUPERFICIE, -MAR, MAR, Enum.Material.Water)
	llenar(t, -P, P, fondo - Mapa.PARED, fondo, -P, P, Enum.Material.Basalt)
	for _, z in Zonas.LISTA do
		local y0 = ajustar(Mapa.yDeMetros(z.hasta))
		local y1 = math.min(ajustar(Mapa.yDeMetros(z.desde)), tope)
		if y1 > y0 then
			llenar(t, -P, -M, y0, y1, -P, P, Enum.Material.Rock)
			llenar(t, M, P, y0, y1, -P, P, Enum.Material.Rock)
			llenar(t, -M, M, y0, y1, -P, -M, Enum.Material.Rock)
			llenar(t, -M, M, y0, y1, M, P, Enum.Material.Rock)
			llenar(t, -M, M, y0, y1, -M, M, Enum.Material.Water)
		end
	end
end

-- Paredes invisibles: nadie sale de +-LIMITE_MEDIO, del piso a 60 studs sobre el agua.
local function limites(carpeta)
	local L, g = Mapa.LIMITE_MEDIO, 8
	local y0 = Mapa.Y_SUPERFICIE - CAPA_PUEBLO - 4
	local alto = Mapa.Y_SUPERFICIE + 60 - y0
	local cy = y0 + alto / 2
	for _, l in {
		{ Vector3.new(2 * L + 2 * g, alto, g), Vector3.new(0, cy, -(L + g / 2)) }, { Vector3.new(2 * L + 2 * g, alto, g), Vector3.new(0, cy, L + g / 2) },
		{ Vector3.new(g, alto, 2 * L), Vector3.new(-(L + g / 2), cy, 0) }, { Vector3.new(g, alto, 2 * L), Vector3.new(L + g / 2, cy, 0) },
	} do
		local p = Piezas.nueva(carpeta, { nombre = "Limite", tam = l[1], color = Color3.fromRGB(40, 56, 74), transp = 1, colision = true, cf = CFrame.new(l[2]) })
		p.CanQuery = false
	end
end

-- Piso marcado del ring del jefe: disco de borde luminoso sobre la compuerta, con pilares.
local function ring(modelo, zona, indice, yPlaca, acento)
	local a = Mapa.anillo(zona.hasta)
	local y = yPlaca + 2
	local d = 2 * a.radio
	Piezas.nueva(modelo, { nombre = "Borde", forma = Enum.PartType.Cylinder, tam = Vector3.new(0.4, d, d), color = acento,
		material = Enum.Material.Neon, transp = 0.25, cf = CFrame.new(0, y + 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	Piezas.nueva(modelo, { nombre = "Piso", forma = Enum.PartType.Cylinder, tam = Vector3.new(0.3, d - 8, d - 8),
		color = Color3.fromRGB(21, 41, 63), material = Enum.Material.Slate,
		cf = CFrame.new(0, y + 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	for k = 1, PILARES do
		local ang = (k - 1) * 2 * math.pi / PILARES
		local x, z = math.cos(ang) * a.radio, math.sin(ang) * a.radio
		local pilar = Piezas.nueva(modelo, { nombre = "Pilar", tam = Vector3.new(4, 40, 4), color = Color3.fromRGB(42, 74, 104),
			material = Enum.Material.Slate, colision = true, cf = CFrame.new(x, y + 20, z) })
		Piezas.nueva(modelo, { nombre = "Luz", tam = Vector3.new(4.4, 1.2, 4.4), color = acento, material = Enum.Material.Neon,
			cf = CFrame.new(x, y + 40.6, z) })
		if k == 1 then
			Piezas.cartel(pilar, "A guardian waits below.", Color3.fromRGB(232, 245, 251), 16, 3, 24)
		end
	end
end

-- Rejilla de 4 x 4 paneles de 40 studs sobre la placa (la ve todo el mundo; la abre, solo en su cliente, quien vence al jefe).
local function panel(l, cf, m)
	Piezas.nueva(m, { nombre = "Panel", tam = Vector3.new(l - 0.6, 1.4, l - 0.6), color = METAL, material = Enum.Material.Metal, cf = cf * CFrame.new(0, 0.7, 0) })
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			Piezas.nueva(m, { nombre = "Remache", forma = Enum.PartType.Cylinder, tam = Vector3.new(0.5, 3, 3), color = Color3.fromRGB(163, 188, 203),
				material = Enum.Material.Metal, cf = cf * CFrame.new(dx * l * 0.4, 1.5, dz * l * 0.4) * CFrame.Angles(0, 0, math.pi / 2) })
		end
	end
end

local function vista(carpeta, indice, zona, y)
	local m = Instance.new("Model")
	m.Name = "Vista" .. indice
	m:SetAttribute("Zona", indice)
	m:SetAttribute("Jefe", zona.jefe)
	for f = 1, 4 do
		for c = 1, 4 do
			local inst = Piezas.colocar("compuerta-panel", { cf = CFrame.new(-80 + 40 * (c - 0.5), y + 2, -80 + 40 * (f - 0.5)), lado = 40,
				padre = m, apoyar = true, respaldo = panel })
			if inst then
				inst.Name = "Panel" .. f .. c
			end
		end
	end
	m.Parent = carpeta
end

-- Una compuerta por zona con jefe: placa de pozo a pozo. La abren, solo en el cliente, los que vencieron al jefe.
local function compuertas(carpeta)
	local lista = {}
	for i, z in Zonas.LISTA do
		if z.jefe then
			local y = Mapa.yDeMetros(z.hasta)
			local placa = Piezas.nueva(carpeta, { nombre = "Compuerta" .. i, tam = Vector3.new(LADO_COMPUERTA, 4, LADO_COMPUERTA),
				color = Piezas.color(z.agua), material = Enum.Material.Neon, transp = 0.45, colision = true, cf = CFrame.new(0, y, 0) })
			placa:SetAttribute("Zona", i)
			placa:SetAttribute("Jefe", z.jefe)
			local j = Jefes.porId[z.jefe]
			Piezas.cartel(placa, "Locked. Defeat " .. (j and j.nombre or "the guardian") .. " to pass.",
				Color3.fromRGB(232, 245, 251), 18, 3, 6)
			local c = Paleta.acento(z.matiz)
			local m = Instance.new("Model")
			m.Name = "Ring" .. i
			ring(m, z, i, y, Color3.fromHSV(c.h, c.s, c.v))
			m.Parent = carpeta
			vista(carpeta, i, z, y)
			lista[i] = placa
		end
	end
	return lista
end

-- Crea `workspace.Mar` con todas sus carpetas, el terreno y el pueblo. Devuelve el `mundo` que usa el servidor.
function Construir.construir()
	local raiz = Instance.new("Folder")
	raiz.Name = Mapa.CARPETAS.raiz
	local carpetas = {}
	for clave, nombre in Mapa.CARPETAS do
		if clave ~= "raiz" then
			local f = Instance.new("Folder")
			f.Name = nombre
			f.Parent = raiz
			carpetas[nombre] = f
		end
	end
	local base = Instance.new("Folder")
	base.Name = "Pueblo"
	base.Parent = raiz
	local t0 = os.clock()
	terreno()
	limites(base)
	local puestos = Pueblo.construir(carpetas, base)
	local placas = compuertas(carpetas[Mapa.CARPETAS.compuertas])
	for nombre, paso in { cielo = Cielo.construir, fondo = Fondo.construir } do
		if not pcall(paso, raiz) then
			warn("[GoDeeper] " .. nombre .. "-error")
		end
	end
	raiz.Parent = workspace
	print(string.format("[GoDeeper] mundo en %.1f s", os.clock() - t0))
	return { raiz = raiz, carpetas = carpetas, compuertas = placas, puestos = puestos }
end

return table.freeze(Construir)
