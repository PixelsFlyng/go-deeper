--!nonstrict
-- Kit de interfaz: pantalla, texto, boton, tarjeta, lista, barra, movimiento y acento.
-- Los controles mas grandes (interruptor, deslizador, segmentos, hoja, punto) estan en UiControles
-- y quedan disponibles desde aca (Ui.interruptor, ...).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Tema = require("./Tema")

local Ui = {}

local escalaTexto = 1
local reducir = false
local hue = Tema.HUE_INICIAL

local textos = setmetatable({}, { __mode = "k" }) -- TextLabel/TextButton -> tamano base
local acentuados = setmetatable({}, { __mode = "k" }) -- instancia -> { [propiedad] = fuerte }
local escalasPantalla = {}

local function redondear(n)
	return math.floor(n + 0.5)
end

-- ---------------------------------------------------------------------------------------------
-- Acento (cambia con la zona) y ajustes generales
-- ---------------------------------------------------------------------------------------------

local function colorAcento(fuerte)
	return if fuerte then Tema.acentoFuerte(hue) else Tema.acento(hue)
end

-- Pinta inst[propiedad] con el acento y lo repinta cada vez que cambia el matiz.
function Ui.acentuar(inst, propiedad, fuerte)
	local props = acentuados[inst]
	if not props then
		props = {}
		acentuados[inst] = props
	end
	props[propiedad] = fuerte == true
	inst[propiedad] = colorAcento(fuerte)
end

function Ui.desacentuar(inst, propiedad)
	local props = acentuados[inst]
	if props then
		props[propiedad] = nil
	end
end

function Ui.fijarHue(h)
	if type(h) ~= "number" or h ~= h then
		return
	end
	hue = h % 360
	for inst, props in acentuados do
		for propiedad, fuerte in props do
			inst[propiedad] = colorAcento(fuerte)
		end
	end
end

function Ui.hue()
	return hue
end

function Ui.fijarEscalaTexto(f)
	if type(f) ~= "number" or f ~= f or f < 0.5 or f > 2 then
		return
	end
	escalaTexto = f
	for label, base in textos do
		label.TextSize = redondear(base * f)
	end
end

function Ui.fijarMovimientoReducido(b)
	reducir = b == true
end

function Ui.movimientoReducido()
	return reducir
end

function Ui.tween(inst, seg, props, estilo, direccion)
	if reducir or seg <= 0 then
		for k, v in props do
			inst[k] = v
		end
		return nil
	end
	local tween = TweenService:Create(
		inst,
		TweenInfo.new(seg, estilo or Enum.EasingStyle.Quad, direccion or Enum.EasingDirection.Out),
		props
	)
	tween:Play()
	return tween
end

-- ---------------------------------------------------------------------------------------------
-- Pantalla
-- ---------------------------------------------------------------------------------------------

local function escalaPorAlto()
	local cam = workspace.CurrentCamera
	if not cam then
		return 1
	end
	local UIS = game:GetService("UserInputService")
	local tactil = UIS.TouchEnabled and not UIS.KeyboardEnabled
	return math.clamp(cam.ViewportSize.Y / 720, if tactil then 1 else 0.75, 2.5)
end

local function actualizarEscalas()
	local s = escalaPorAlto()
	for _, e in escalasPantalla do
		e.Scale = s
	end
end

local escuchandoCamara = false
local function escucharCamara()
	if escuchandoCamara then
		return
	end
	escuchandoCamara = true
	local function conectar()
		local cam = workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(actualizarEscalas)
		end
		actualizarEscalas()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(conectar)
	conectar()
end

-- ScreenGui que sobrevive a la muerte, respeta las zonas seguras y escala por el alto (base 720).
function Ui.pantalla(nombre, orden)
	local gui = Instance.new("ScreenGui")
	gui.Name = nombre
	gui.ResetOnSpawn = false
	gui.DisplayOrder = orden or 0
	-- El HUD y los paneles esquivan los botones de Roblox (menu, chat); el resto, solo los bordes del dispositivo.
	gui.ScreenInsets = if nombre == "Hud" or nombre == "Paneles" then Enum.ScreenInsets.CoreUISafeInsets else Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local escala = Instance.new("UIScale")
	escala.Name = "EscalaPantalla"
	escala.Scale = escalaPorAlto()
	escala.Parent = gui
	table.insert(escalasPantalla, escala)
	escala.Destroying:Once(function()
		local i = table.find(escalasPantalla, escala)
		if i then
			table.remove(escalasPantalla, i)
		end
	end)
	escucharCamara()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- ---------------------------------------------------------------------------------------------
-- Piezas
-- ---------------------------------------------------------------------------------------------

local function esquina(padre, radio)
	local c = Instance.new("UICorner")
	c.CornerRadius = if radio then UDim.new(0, radio) else UDim.new(0.5, 0)
	c.Parent = padre
	return c
end

local function trazo(padre, color, grosor)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = grosor
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = padre
	return s
end

-- Marco de foco para control y teclado: UIStroke de 2 px en el color del texto.
local foco
local function objetoFoco()
	if not foco then
		foco = Instance.new("Frame")
		foco.Name = "Foco"
		foco.BackgroundTransparency = 1
		foco.Size = UDim2.fromScale(1, 1)
		esquina(foco, Tema.radio.boton)
		trazo(foco, Tema.color.Texto, 2)
	end
	return foco
end
Ui.objetoFoco = objetoFoco

local function registrarTexto(label, tam)
	textos[label] = tam
	label.TextSize = redondear(tam * escalaTexto)
end

function Ui.esquina(padre, radio)
	return esquina(padre, radio)
end

function Ui.trazo(padre, color, grosor)
	return trazo(padre, color, grosor)
end

-- { texto, tam, color, fuente, alinear, padre, truncar }. Con `truncar` es de una linea con "..." y alto fijo;
-- sin eso, parte en renglones y crece hacia abajo.
function Ui.texto(o)
	local tam = o.tam or Tema.tam.normal
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Text = o.texto or ""
	l.TextColor3 = o.color or Tema.color.Texto
	l.Font = o.fuente or Tema.fuente.texto
	l.TextXAlignment = o.alinear or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	if o.truncar then
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.TextWrapped = false
		l.Size = UDim2.new(1, 0, 0, math.ceil(tam * 1.4))
	else
		l.TextWrapped = true
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Size = UDim2.new(1, 0, 0, 0)
	end
	registrarTexto(l, tam)
	l.Parent = o.padre
	return l
end

function Ui.tarjeta(o)
	local f = Instance.new("Frame")
	f.Name = "Tarjeta"
	f.BackgroundColor3 = Tema.color.Panel
	f.BorderSizePixel = 0
	if o.alto then
		f.Size = UDim2.new(1, 0, 0, o.alto)
	else
		f.Size = UDim2.new(1, 0, 0, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
	end
	esquina(f, Tema.radio.tarjeta)
	local s = trazo(f, Tema.color.Borde, 1)
	s.Name = "Borde"
	f.Parent = o.padre
	return f
end

-- Una tarjeta comprable lleva el borde en el acento y mas grueso.
function Ui.resaltarTarjeta(tarjeta, activo)
	local s = tarjeta:FindFirstChild("Borde")
	if not s then
		return
	end
	if activo then
		s.Thickness = 2
		Ui.acentuar(s, "Color", false)
	else
		s.Thickness = 1
		Ui.desacentuar(s, "Color")
		s.Color = Tema.color.Borde
	end
end

function Ui.lista(o)
	local s = Instance.new("ScrollingFrame")
	s.Name = "Lista"
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Size = UDim2.fromScale(1, 1)
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ScrollBarThickness = 4
	s.ScrollBarImageColor3 = Tema.color.Borde
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, o.espacio or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = s
	s.Parent = o.padre
	return s
end

function Ui.barra(o)
	local alto = o.alto or 10
	local pista = Instance.new("Frame")
	pista.Name = "Barra"
	pista.BackgroundColor3 = Tema.color.Panel2
	pista.BorderSizePixel = 0
	pista.Size = UDim2.new(1, 0, 0, alto)
	esquina(pista)
	local relleno = Instance.new("Frame")
	relleno.Name = "Relleno"
	relleno.BorderSizePixel = 0
	relleno.Size = UDim2.fromScale(0, 1)
	Ui.acentuar(relleno, "BackgroundColor3", false)
	esquina(relleno)
	relleno.Parent = pista
	local etiqueta
	if alto >= 14 then
		etiqueta = Ui.texto({
			texto = "", tam = Tema.tam.chico, fuente = Tema.fuente.titulo,
			alinear = Enum.TextXAlignment.Center, padre = pista, truncar = true,
		})
		etiqueta.Size = UDim2.fromScale(1, 1)
		etiqueta.ZIndex = 2
		etiqueta.TextStrokeColor3 = Tema.color.Fondo
		etiqueta.TextStrokeTransparency = 0.5
	end
	pista.Parent = o.padre
	local obj = { instancia = pista }
	function obj:fijar(p)
		if type(p) ~= "number" or p ~= p then
			p = 0
		end
		Ui.tween(relleno, 0.15, { Size = UDim2.fromScale(math.clamp(p, 0, 1), 1) })
	end
	function obj:fijarTexto(t)
		if etiqueta then
			etiqueta.Text = t
		end
	end
	return obj
end

-- { texto, estilo = "primario"|"secundario"|"peligro", alPulsar, padre, ancho? }.
function Ui.boton(o)
	local estilo = o.estilo or "primario"
	local habilitado, resaltado = true, false

	local b = Instance.new("TextButton")
	b.Name = "Boton"
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.Font = Tema.fuente.titulo
	b.Text = o.texto or ""
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Size = if o.ancho then UDim2.new(0, o.ancho, 0, Tema.ALTO_TOQUE) else UDim2.new(1, 0, 0, Tema.ALTO_TOQUE)
	b.SelectionImageObject = objetoFoco()
	registrarTexto(b, math.max(Tema.tam.normal, Tema.TEXTO_MIN))
	esquina(b, Tema.radio.boton)
	local borde = trazo(b, Tema.color.Borde, 1)
	local pulso = Instance.new("UIScale")
	pulso.Parent = b

	local function pintar()
		Ui.desacentuar(b, "BackgroundColor3")
		Ui.desacentuar(borde, "Color")
		borde.Transparency = 1
		borde.Thickness = 1
		if not habilitado then
			b.BackgroundColor3 = Tema.color.Panel2
			b.TextColor3 = Tema.color.TextoTenue
		elseif estilo == "primario" then
			Ui.acentuar(b, "BackgroundColor3", false)
			b.TextColor3 = Tema.color.SobreAcento
		elseif estilo == "peligro" then
			b.BackgroundColor3 = Tema.color.Peligro
			b.TextColor3 = Tema.color.SobreAcento
		else
			b.BackgroundColor3 = Tema.color.Panel2
			b.TextColor3 = Tema.color.Texto
			borde.Color = Tema.color.Borde
			borde.Transparency = 0
		end
		if resaltado then
			Ui.acentuar(borde, "Color", false)
			borde.Thickness = 2
			borde.Transparency = 0
		end
	end
	pintar()

	local conexiones = {}
	table.insert(conexiones, b.Activated:Connect(function()
		if habilitado and o.alPulsar then
			o.alPulsar()
		end
	end))
	local function pulsar(abajo)
		if habilitado then
			Ui.tween(pulso, 0.08, { Scale = if abajo then 0.96 else 1 })
		end
	end
	table.insert(conexiones, b.MouseButton1Down:Connect(function()
		pulsar(true)
	end))
	table.insert(conexiones, b.MouseButton1Up:Connect(function()
		pulsar(false)
	end))
	table.insert(conexiones, b.MouseLeave:Connect(function()
		pulsar(false)
	end))
	b.Parent = o.padre

	local obj = { instancia = b }
	function obj:fijarTexto(t)
		b.Text = t
	end
	function obj:fijarHabilitado(v)
		habilitado = v == true
		pintar()
	end
	function obj:fijarResaltado(v)
		resaltado = v == true
		pintar()
	end
	function obj:fijarEstilo(e)
		estilo = e
		pintar()
	end
	function obj:destruir()
		for _, c in conexiones do
			c:Disconnect()
		end
		table.clear(conexiones)
		b:Destroy()
	end
	return obj
end

-- Suma Ui.interruptor, Ui.deslizador, Ui.segmentos, Ui.hoja y Ui.punto (viven en UiControles).
require("./UiControles").instalar(Ui)

return Ui
