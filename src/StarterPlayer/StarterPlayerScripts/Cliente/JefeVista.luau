--!nonstrict
-- Jefes en pantalla: el modelo local que sigue a la pieza de golpe del servidor, cómo se prepara en cada aviso, las marcas
-- grandes de cada ataque (se llenan hasta que cae), el destello al recibir daño y la muerte. Sin barra ni "expuesto":
-- la barra grande es de JefeBarra. Quien ya lo venció no ve el jefe; quien lo vence en esta sesión ve cómo muere.
local RunService = game:GetService("RunService")
local Formas = require("./Formas")
local Tema = require("./Tema")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local JefeLogica = require("@game/ReplicatedStorage/Compartido/Buceo/Jefe")

local JefeVista = {}

local RETROCESO = 9 -- studs que se echa para atras en el aviso de una embestida
local MAX_VISTA = 520 -- studs: mas lejos no se dibuja ni se anima
local DURACION_MUERTE = 2.2 -- s
local MAX_CIRCULOS = 4 -- los de la lluvia mas grande
local DISCO = CFrame.Angles(0, 0, math.pi / 2) -- el cilindro de Roblox va a lo largo de X: lo paramos

local function ataqueDe(def, id)
	for _, a in def.ataques do
		if a.id == id then
			return a
		end
	end
	return nil
end

local function parte(nombre, forma, material, color)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = forma
	p.Material = material
	p.Color = color
	p.Transparency = 1
	p.Size = Vector3.one
	return p
end

local function nuevoCirculo()
	return {
		borde = parte("Borde", Enum.PartType.Cylinder, Enum.Material.Neon, Tema.color.Peligro),
		interior = parte("Interior", Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, Tema.color.Fondo),
		relleno = parte("Relleno", Enum.PartType.Cylinder, Enum.Material.Neon, Tema.color.Peligro),
		esfera = parte("Esfera", Enum.PartType.Ball, Enum.Material.SmoothPlastic, Tema.color.Peligro),
	}
end

-- Un disco de borde marcado con el radio exacto (y la esfera tenue del mismo radio, porque el golpe es en 3D) que se llena.
local function ponerCirculo(c, centro, radio, avance, pulso, golpe)
	local d = radio * 2
	local di = math.max(d - 2.4, 0.5)
	local base = CFrame.new(centro) * DISCO
	c.borde.Size = Vector3.new(0.4, d, d)
	c.borde.CFrame = base
	c.interior.Size = Vector3.new(0.5, di, di)
	c.interior.CFrame = base
	c.relleno.Size = Vector3.new(0.6, math.max(di * avance, 0.05), math.max(di * avance, 0.05))
	c.relleno.CFrame = base
	c.esfera.Size = Vector3.one * d
	c.esfera.CFrame = CFrame.new(centro)
	c.borde.Transparency = pulso
	c.interior.Transparency = 0.6
	c.relleno.Transparency = if golpe then 0.15 else 0.35
	c.esfera.Transparency = if golpe then 0.8 else 0.9
end

local function ocultar(marcas)
	for _, c in marcas.circulos do
		for _, p in c do
			p.Transparency = 1
		end
	end
	for _, p in { marcas.franja, marcas.franjaRelleno, marcas.pulso, marcas.pulsoRelleno } do
		p.Transparency = 1
	end
end

function JefeVista.nuevo(ctx)
	local vista = {}
	local carpeta = Instance.new("Folder")
	carpeta.Name = "JefeVista"
	carpeta.Parent = workspace
	local visuales = {} -- [pieza del servidor] = { modelo, def, zona, marcas, ... }
	local servidor

	local function crear(def, zona)
		local modelo = Formas.crear(def)
		modelo.Name = "Jefe" .. zona
		modelo.PrimaryPart:SetAttribute("Zona", zona)
		local brillo = Instance.new("Highlight")
		brillo.Adornee = modelo
		brillo.FillColor = Color3.new(1, 1, 1)
		brillo.OutlineColor = Tema.color.Luz
		brillo.FillTransparency = 1
		brillo.OutlineTransparency = 0.55 -- contorno siempre visible: la niebla del ring no lo oculta
		brillo.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		brillo.Parent = modelo
		local luz = Instance.new("PointLight") -- la luz del ring sobre el jefe
		luz.Color = Color3.new(1, 1, 1)
		luz.Range = 60
		luz.Brightness = 3
		luz.Parent = modelo.PrimaryPart
		local marcas = {
			circulos = {},
			franja = parte("Franja", Enum.PartType.Cylinder, Enum.Material.Neon, Tema.color.Peligro),
			franjaRelleno = parte("FranjaRelleno", Enum.PartType.Cylinder, Enum.Material.Neon, Tema.color.Peligro),
			pulso = parte("Pulso", Enum.PartType.Ball, Enum.Material.SmoothPlastic, Tema.color.Peligro),
			pulsoRelleno = parte("PulsoRelleno", Enum.PartType.Ball, Enum.Material.Neon, Tema.color.Peligro),
		}
		for i = 1, MAX_CIRCULOS do
			marcas.circulos[i] = nuevoCirculo()
		end
		-- fuera del modelo: PivotTo y ScaleTo no las tocan
		for _, c in marcas.circulos do
			for _, p in c do
				p.Parent = carpeta
			end
		end
		for _, p in { marcas.franja, marcas.franjaRelleno, marcas.pulso, marcas.pulsoRelleno } do
			p.Parent = carpeta
		end
		modelo.Parent = carpeta
		return { modelo = modelo, def = def, zona = zona, brillo = brillo, marcas = marcas, escala = 1, destello = 0 }
	end

	local function quitar(v)
		v.modelo:Destroy()
		for _, c in v.marcas.circulos do
			for _, p in c do
				p:Destroy()
			end
		end
		for _, p in { v.marcas.franja, v.marcas.franjaRelleno, v.marcas.pulso, v.marcas.pulsoRelleno } do
			p:Destroy()
		end
	end

	-- Los puntos de una lluvia salen de la misma funcion que usa el servidor: se calculan una vez por semilla.
	local function puntosLluvia(v, ataque, centro, objetivo, semilla)
		if v.lluviaSemilla ~= semilla then
			v.lluviaSemilla = semilla
			local o = { x = objetivo.X, y = objetivo.Y, z = objetivo.Z }
			local c = { x = centro.X, y = centro.Y, z = centro.Z }
			v.lluvia = if JefeLogica.puntosLluvia then JefeLogica.puntosLluvia(o, c, ataque, semilla) else { o }
		end
		return v.lluvia
	end

	-- Muerte (solo para quien lo vencio): tiembla, destella, se da vuelta, se hunde y se desvanece.
	local function morir(v)
		local e = os.clock() - v.muerte.t0
		local cf = v.muerte.cf
		if e >= DURACION_MUERTE then
			v.modelo.Parent = nil
			v.fin = true
			return
		end
		local tam = v.def.tamano
		if e < 0.6 then
			cf = cf + Vector3.new(math.sin(e * 70), math.sin(e * 83 + 1), math.sin(e * 61 + 2)) * 0.6
			v.brillo.FillTransparency = 0.6 + 0.3 * math.sin(e * 40)
		elseif e < 0.75 then
			v.brillo.FillTransparency = 0 -- el destello blanco
		else
			local k = (e - 0.75) / (DURACION_MUERTE - 0.75)
			cf = cf * CFrame.Angles(0, 0, math.pi * k) + Vector3.new(0, -k * tam * 0.6, 0)
			v.brillo.FillTransparency = 1
			for p, original in v.partes do
				p.Transparency = original + (1 - original) * k
			end
		end
		if not v.estallo and e >= 0.6 then
			v.estallo = true
			if ctx.fx then
				ctx.fx.estallido(cf.Position, Tema.color.Texto, 24)
			end
			if ctx.sonido then
				ctx.sonido.reproducir("jefeMuere")
			end
		end
		v.modelo:PivotTo(cf)
	end

	local function empezarMuerte(v)
		v.muerte = { t0 = os.clock(), cf = v.modelo:GetPivot() }
		v.partes = {}
		for _, p in v.modelo:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Blanco" then
				v.partes[p] = p.Transparency
			end
		end
		v.brillo.OutlineTransparency = 1
		ocultar(v.marcas)
	end

	local function actualizar(pieza, v, ahora, camPos)
		local def = v.def
		local marcas = v.marcas
		local fase = pieza:GetAttribute("Fase") or "espera"
		local ataque = ataqueDe(def, pieza:GetAttribute("Ataque") or "")
		local fin = pieza:GetAttribute("FaseFin") or ahora
		local centro = pieza.Position
		local pos = centro + Vector3.new(0, math.sin(ahora * 1.2 + v.zona) * 1.2, 0) -- flota
		local objetivo = Vector3.new(pieza:GetAttribute("OX") or centro.X, pieza:GetAttribute("OY") or centro.Y, pieza:GetAttribute("OZ") or centro.Z)
		local reducido = ctx.ui.movimientoReducido()
		local pulso = if reducido then 0.3 else 0.15 + 0.2 * (0.5 + 0.5 * math.sin(os.clock() * 2 * math.pi / 0.6))
		local tam = def.tamano
		local escala = 1
		local giro = CFrame.identity
		ocultar(marcas)

		local activo = ataque ~= nil and (fase == "aviso" or fase == "ataque")
		if activo then
			local golpe = fase == "ataque"
			local aviso = math.max(ataque.aviso, 0.1)
			local avance = if golpe then 1 else math.clamp(1 - (fin - ahora) / aviso, 0, 1)
			local k = if golpe then math.clamp(1 - (fin - ahora) / math.max(ataque.duracion, 0.1), 0, 1) else 0
			if ataque.tipo == "area" then
				ponerCirculo(marcas.circulos[1], objetivo, ataque.radio, avance, pulso, golpe)
				-- se agacha y levanta las pinzas; al caer, el golpe
				pos -= Vector3.new(0, tam * 0.12 * avance, 0)
				giro = CFrame.Angles(if golpe then -0.5 * math.sin(k * math.pi) else 0.35 * avance, 0, 0)
			elseif ataque.tipo == "lluvia" then
				local puntos = puntosLluvia(v, ataque, centro, objetivo, pieza:GetAttribute("Semilla") or 1)
				for i, p in puntos do
					if marcas.circulos[i] then
						ponerCirculo(marcas.circulos[i], Vector3.new(p.x, p.y, p.z), ataque.radio, avance, pulso, golpe)
					end
				end
				pos += Vector3.new(0, tam * 0.15 * avance, 0) -- sube y tiembla
				giro = CFrame.Angles(0, 0, if reducido then 0 else math.sin(os.clock() * 40) * 0.05 * avance)
			elseif ataque.tipo == "embestida" then
				local dir = objetivo - centro
				dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
				local atras = pos - dir * RETROCESO
				pos = if golpe then atras:Lerp(objetivo, math.sin(k * math.pi)) else pos:Lerp(atras, avance)
				local largo = (objetivo - centro).Magnitude
				if largo > 0.5 then
					local ancho = ataque.radio * 2
					marcas.franja.Size = Vector3.new(largo, ancho, ancho)
					marcas.franja.CFrame = CFrame.lookAt(centro:Lerp(objetivo, 0.5), objetivo) * CFrame.Angles(0, math.pi / 2, 0)
					marcas.franja.Transparency = 0.8
					marcas.franjaRelleno.Size = Vector3.new(math.max(largo * avance, 0.05), ancho * 0.7, ancho * 0.7)
					marcas.franjaRelleno.CFrame = CFrame.lookAt(centro:Lerp(objetivo, avance / 2), objetivo) * CFrame.Angles(0, math.pi / 2, 0)
					marcas.franjaRelleno.Transparency = if golpe then 0.2 else pulso + 0.3
				end
			elseif ataque.tipo == "pulso" then
				escala = 1 + 0.25 * avance
				local d = ataque.radio * 2
				marcas.pulso.Size = Vector3.one * d
				marcas.pulso.CFrame = CFrame.new(pos)
				marcas.pulso.Transparency = 0.9
				marcas.pulsoRelleno.Size = Vector3.one * d * (if golpe then 1 else 0.3 + 0.7 * avance)
				marcas.pulsoRelleno.CFrame = CFrame.new(pos)
				marcas.pulsoRelleno.Transparency = if golpe then 0.5 else pulso + 0.3
			end
		end

		-- mira al objetivo mientras ataca y, si no, al buzo mas cercano (solo en horizontal)
		local mira = if activo then objetivo else Vector3.new(camPos.X, pos.Y, camPos.Z)
		local cf = if (mira - pos).Magnitude > 0.5 then CFrame.lookAt(pos, mira) else CFrame.new(pos)
		v.modelo:PivotTo(cf * giro)
		if math.abs(v.escala - escala) > 0.004 then
			v.escala = escala
			v.modelo:ScaleTo(escala)
		end

		-- destello blanco ~0,1 s al bajar la vida (el servidor ya aplico el golpe) y sonido del aviso (una vez por fase)
		local vida = pieza:GetAttribute("Vida") or 0
		if v.vida and vida < v.vida - 0.001 then
			v.destello = os.clock() + 0.1
			if ctx.fx then
				ctx.fx.golpeJefe(pos)
			end
		end
		v.vida = vida
		v.brillo.FillTransparency = if os.clock() < v.destello then 0.15 else 1
		if fase ~= v.fase then
			if fase == "aviso" and ctx.sonido then
				ctx.sonido.reproducir("jefeAviso")
			end
			v.fase = fase
		end
	end

	local function bucle()
		local cam = workspace.CurrentCamera
		local estado = ctx.espejo.estado()
		if not cam or not servidor or not estado then
			return
		end
		local ahora = workspace:GetServerTimeNow()
		for pieza, v in visuales do
			if not pieza.Parent then
				quitar(v)
				visuales[pieza] = nil
			end
		end
		local camPos = cam.CFrame.Position
		for _, pieza in servidor:GetChildren() do
			local def = Jefes.porId[pieza:GetAttribute("JefeId") or ""]
			local zona = pieza:GetAttribute("Zona")
			if def and zona and Zonas.LISTA[zona] then
				local vencido = estado.jefes ~= nil and estado.jefes[def.id] == true
				local v = visuales[pieza]
				if vencido and not v then
					continue -- entro con el jefe ya vencido: no lo ve, sin animacion
				end
				if not v then
					v = crear(def, zona)
					visuales[pieza] = v
				end
				if v.fin then
					continue
				elseif vencido then
					if not v.muerte then
						empezarMuerte(v)
					end
					morir(v)
				elseif (camPos - pieza.Position).Magnitude > MAX_VISTA then
					v.modelo.Parent = nil
					ocultar(v.marcas)
				else
					v.modelo.Parent = carpeta
					actualizar(pieza, v, ahora, camPos)
				end
			end
		end
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		servidor = mar and mar:WaitForChild(Mapa.CARPETAS.jefes, 60)
	end)
	local fallas = 0
	RunService.RenderStepped:Connect(function()
		if not pcall(bucle) then
			fallas += 1
			if fallas == 1 then
				warn("[GoDeeper] jefe-vista-error")
			end
		end
	end)

	return vista
end

return JefeVista
