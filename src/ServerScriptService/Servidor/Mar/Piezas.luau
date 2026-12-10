--!nonstrict
-- Ayudas para armar piezas del mundo: anclado y sin colision salvo que se pida; carteles flotantes de texto fijo.
local Malla = require("@game/ReplicatedStorage/Vista/Malla")

local Piezas = {}

-- Los datos de colores vienen como { r, g, b } o { r = , g = , b = } (0..255).
function Piezas.color(c)
	return Color3.fromRGB(c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0)
end

-- o: nombre, tam, cf, color, material, forma, transp, colision (bool), anclada (false para sueltas).
function Piezas.nueva(padre, o)
	local p = Instance.new("Part")
	p.Name = o.nombre or "Pieza"
	p.Anchored = o.anclada ~= false
	p.CanCollide = o.colision == true
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Shape = o.forma or Enum.PartType.Block
	p.Size = o.tam
	p.CFrame = o.cf
	p.Color = o.color
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.Transparency = o.transp or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
	return p
end

-- Modelo de respaldo: `llenar(modelo)` arma las piezas con posiciones absolutas y el pivote queda en `cf`.
function Piezas.modelo(cf, llenar)
	local m = Instance.new("Model")
	llenar(m)
	m.WorldPivot = cf
	return m
end

-- Techo a dos aguas sobre `cf` (centro de la base del techo): `ancho` en x, `largo` en z, `alto` de la cumbrera.
function Piezas.techo(padre, cf, ancho, largo, alto, color)
	local medio = ancho / 2
	local ang = math.atan2(alto, medio)
	local lado = math.sqrt(medio * medio + alto * alto)
	for _, s in { -1, 1 } do
		Piezas.nueva(padre, { nombre = "Techo", tam = Vector3.new(lado + 0.6, 0.6, largo + 1), color = color, colision = false,
			cf = cf * CFrame.new(s * medio / 2, alto / 2, 0) * CFrame.Angles(0, 0, -s * ang) })
	end
end

-- Coloca un modelo del catalogo (Malla) o, si no esta importado, su respaldo de piezas.
-- o: cf (centro, o la base si `apoyar`), lado, padre, colision, apoyar (true = la base apoya en cf),
-- respaldo = function(lado, cf) -> Instance (piezas ya ubicadas desde cf). Devuelve la instancia o nil.
function Piezas.colocar(nombre, o)
	local function respaldo(lado)
		return o.respaldo and Piezas.modelo(o.cf, function(m)
			o.respaldo(lado or o.lado, o.cf, m)
		end) or nil
	end
	local inst = Malla.crear(nombre, { cframe = o.cf, lado = o.lado, anclada = true, colision = o.colision == true, respaldo = respaldo })
	if inst and o.apoyar then
		Malla.apoyar(inst, o.cf)
	end
	if inst then
		inst.Parent = o.padre
	end
	return inst
end

-- Cartel de madera (tablon oscuro, letras claras, borde del color de la casa) que se lee de lejos.
function Piezas.tablon(pieza, texto, borde, ancho, alto, desplazamiento)
	local g = Instance.new("BillboardGui")
	g.Name = "Cartel"
	g.Size = UDim2.fromScale(ancho, alto)
	g.StudsOffset = Vector3.new(0, desplazamiento or 0, 0)
	g.AlwaysOnTop = false
	g.MaxDistance = 260
	g.LightInfluence = 0
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(59, 42, 26)
	f.BorderSizePixel = 0
	f.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.12, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = borde
	s.Thickness = 3
	s.Parent = f
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.9, 0.7)
	t.Position = UDim2.fromScale(0.05, 0.15)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.Text = texto
	t.TextColor3 = Color3.fromRGB(255, 243, 214)
	t.Parent = f
	g.Parent = pieza
	return g
end

-- Cartel con texto fijo (tamano en studs, se lee desde lejos).
function Piezas.cartel(pieza, texto, color, ancho, alto, desplazamiento)
	local g = Instance.new("BillboardGui")
	g.Name = "Cartel"
	g.Size = UDim2.fromScale(ancho, alto)
	g.StudsOffset = Vector3.new(0, desplazamiento or 0, 0)
	g.AlwaysOnTop = false
	g.MaxDistance = 220
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.Text = texto
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.4
	t.TextStrokeColor3 = Color3.fromRGB(5, 11, 20)
	t.Parent = g
	g.Parent = pieza
	return g
end

return table.freeze(Piezas)
