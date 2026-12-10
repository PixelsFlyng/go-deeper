--!nonstrict
-- Efectos con tope y pool: numeros "+N" y destellos en pantalla, numeros de dano sobre el mundo, chispas en el mundo
-- (captura, golpe al jefe, chapuzon).
-- Respeta "reducir movimiento" y el modo de ahorro.
local RunService = game:GetService("RunService")
local Ui = require("./Ui")
local Tema = require("./Tema")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Criaturas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")

local Fx = {}

local MAX_NUMEROS = 20
local MAX_CHISPAS = 40
local MAX_EMISION = 24 -- particulas por estallido
local RAREZAS = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

function Fx.nuevo(ctx)
	-- Mismo espacio que la camara (pixeles de viewport): sin inset, para poder poner numeros sobre cosas del mundo.
	local gui = Instance.new("ScreenGui")
	gui.Name = "Fx"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 12
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = ctx.jugador:WaitForChild("PlayerGui")
	local fx = {}
	local ahorro = false

	local function esc()
		local cam = workspace.CurrentCamera
		return if cam then math.clamp(cam.ViewportSize.Y / 720, 0.5, 2.5) else 1
	end

	local numeros, chispas = {}, {}
	local iNum, iChispa = 0, 0

	local function de(pool, max, indice, crear)
		local i = indice % max + 1
		local o = pool[i]
		if not o then
			o = crear()
			pool[i] = o
		end
		return o, i
	end

	local function crearNumero()
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.BorderSizePixel = 0
		l.Font = Tema.fuente.numero
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Active = false
		l.TextStrokeColor3 = Tema.color.Fondo
		l.TextStrokeTransparency = 0.5
		l.Visible = false
		l.Parent = gui
		return l
	end

	local function crearChispa()
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(8, 8)
		f.BorderSizePixel = 0
		f.Visible = false
		Ui.esquina(f, 4)
		f.Parent = gui
		return f
	end

	-- x, y en pixeles de pantalla.
	function fx.numero(x, y, texto, opciones)
		local l, i = de(numeros, MAX_NUMEROS, iNum, crearNumero)
		iNum = i
		local k = esc()
		l.Text = texto
		l.TextColor3 = (opciones and opciones.color) or Tema.color.Luz
		l.TextTransparency = 0
		l.TextStrokeTransparency = 0.5
		l.Position = UDim2.fromOffset(x, y)
		l.Visible = true
		l.TextSize = math.floor((if opciones and opciones.grande then 30 else 22) * k)
		l.Size = UDim2.fromOffset(320 * k, 40 * k)
		if Ui.movimientoReducido() then
			task.delay(0.8, function()
				if l.Text == texto then
					l.Visible = false
				end
			end)
			return
		end
		Ui.tween(l, 0.6, { Position = UDim2.fromOffset(x, y - 60 * k), TextTransparency = 1, TextStrokeTransparency = 1 })
		task.delay(0.62, function()
			if l.TextTransparency >= 0.99 then
				l.Visible = false
			end
		end)
	end

	function fx.chispas(x, y, cantidad, color)
		if Ui.movimientoReducido() then
			cantidad = math.min(cantidad, 2)
		end
		if ahorro then
			cantidad = math.ceil(cantidad / 2)
		end
		for _ = 1, cantidad do
			local c, i = de(chispas, MAX_CHISPAS, iChispa, crearChispa)
			iChispa = i
			local a = math.random() * math.pi * 2
			local d = (30 + math.random() * 50) * esc()
			c.BackgroundColor3 = color or Tema.color.Luz
			c.BackgroundTransparency = 0
			c.Position = UDim2.fromOffset(x, y)
			c.Visible = true
			if Ui.movimientoReducido() then
				task.delay(0.3, function()
					c.Visible = false
				end)
			else
				Ui.tween(c, 0.5, { Position = UDim2.fromOffset(x + math.cos(a) * d, y + math.sin(a) * d), BackgroundTransparency = 1 })
				task.delay(0.52, function()
					if c.BackgroundTransparency >= 0.99 then
						c.Visible = false
					end
				end)
			end
		end
	end

	-- Anillo que se agranda desde (x, y).
	function fx.onda(x, y, color)
		if Ui.movimientoReducido() then
			return
		end
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(20, 20)
		Ui.esquina(f, 200)
		local t = Ui.trazo(f, color or Tema.color.Texto, 3)
		f.Parent = gui
		Ui.tween(f, 0.6, { Size = UDim2.fromOffset(240 * esc(), 240 * esc()) })
		Ui.tween(t, 0.6, { Transparency = 1 })
		task.delay(0.65, function()
			f:Destroy()
		end)
	end

	-- Destello de toda la pantalla.
	function fx.destello(color)
		if Ui.movimientoReducido() or ahorro then
			return
		end
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color or Tema.color.Texto
		f.BackgroundTransparency = 0.85
		f.Parent = gui
		Ui.tween(f, 0.5, { BackgroundTransparency = 1 })
		task.delay(0.55, function()
			f:Destroy()
		end)
	end

	function fx.fijarAhorro(b)
		ahorro = b == true
	end

	-- ---- Mundo ----
	-- Un solo emisor compartido: las particulas quedan en el mundo donde nacieron.
	local emisor
	local function emisorMundo()
		if emisor and emisor.Parent then
			return emisor
		end
		local p = Instance.new("Part")
		p.Name = "FxMundo"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(8, 16)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 3
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Parent = p
		p.Parent = workspace
		emisor = p
		return p
	end

	-- Estallido de chispas en un punto del mundo (Vector3).
	function fx.estallido(pos, color, cantidad)
		if Ui.movimientoReducido() then
			return
		end
		local n = math.min(cantidad or 14, MAX_EMISION)
		if ahorro then
			n = math.ceil(n / 2)
		end
		local p = emisorMundo()
		p.Position = pos
		local e = p:FindFirstChildOfClass("ParticleEmitter")
		e.Color = ColorSequence.new(color or Tema.color.Luz)
		e:Emit(n)
	end

	function fx.golpeJefe(pos)
		fx.estallido(pos, Tema.color.Peligro, 18)
	end

	-- Punto de pantalla de una posicion del mundo, o nil si esta detras de la camara.
	local function aPantalla(pos)
		local cam = workspace.CurrentCamera
		if not cam then
			return nil
		end
		local p, dentro = cam:WorldToViewportPoint(pos)
		if not dentro then
			return nil
		end
		return p.X, p.Y
	end

	-- Numero que flota sobre un punto del mundo (Vector3); no hace nada si esta fuera de la pantalla.
	function fx.numeroMundo(pos, texto, color, grande)
		local x, y = aPantalla(pos)
		if x then
			fx.numero(x + (math.random() - 0.5) * 40 * esc(), y, texto, { color = color, grande = grande })
		end
	end

	local function cabeza()
		local pj = ctx.jugador.Character
		local h = pj and pj:FindFirstChild("Head")
		return h and h.Position
	end

	local function sobreElBuzo(texto, color, grande)
		local pos = cabeza()
		local x, y
		if pos then
			x, y = aPantalla(pos + Vector3.new(0, 2, 0))
		end
		local cam = workspace.CurrentCamera
		if not x and cam then
			x, y = cam.ViewportSize.X / 2, cam.ViewportSize.Y * 0.4
		end
		if x then
			fx.numero(x, y, texto, { color = color, grande = grande })
		end
		return pos
	end

	ctx.espejo.alSuceso(function(s)
		if s.tipo == "agarro" then
			local tesoro = type(s.clave) == "string" and string.sub(s.clave, 1, 7) == "tesoro-"
			local pos = sobreElBuzo(`+{s.n or 1}`, Tema.color.Luz, tesoro)
			if pos then
				fx.estallido(pos, Tema.color.Luz, if tesoro then 16 else 6)
			end
		elseif s.tipo == "captura" and s.estado == "ok" then
			-- el contrato no fija el nombre del campo con el tipo de criatura (`tipo` ya es el del suceso)
			local def = Criaturas.porId[s.criatura or s.especie or s.id or ""]
			local texto = if def then `Caught: {def.nombre} ({RAREZAS[def.rareza] or RAREZAS[1]})` else "Caught!"
			local pos = sobreElBuzo(texto, Tema.color.Ok, true)
			if pos then
				fx.estallido(pos, Tema.color.Ok, 20)
			end
		end
	end)

	-- Chapuzon: chispas de agua al cruzar la superficie del mar.
	local antes
	RunService.Heartbeat:Connect(function()
		local pj = ctx.jugador.Character
		local raiz = pj and pj:FindFirstChild("HumanoidRootPart")
		if not raiz then
			antes = nil
			return
		end
		local y = raiz.Position.Y
		if antes and (antes > Mapa.Y_SUPERFICIE) ~= (y > Mapa.Y_SUPERFICIE) then
			fx.estallido(Vector3.new(raiz.Position.X, Mapa.Y_SUPERFICIE, raiz.Position.Z), Color3.fromRGB(150, 220, 255), 18)
			if ctx.sonido then
				ctx.sonido.reproducir("chapuzon")
			end
		end
		antes = y
	end)

	return fx
end

return Fx
