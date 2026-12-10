--!nonstrict
-- Controles del kit de interfaz: interruptor, deslizador, segmentos, hoja y punto de novedad.
-- Se usan como Ui.interruptor{...}: Ui los instala al cargarse (instalar), sin requerirse de vuelta.
local UserInputService = game:GetService("UserInputService")

local Tema = require("./Tema")
local UiControles = {}
local Ui -- lo pone instalar()

local function fila(padre, alto)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.new(1, 0, 0, alto)
	f.Parent = padre
	return f
end

-- { texto, valor, alCambiar(bool), padre }: el estado va escrito, "On" / "Off".
function UiControles.interruptor(o)
	local valor = o.valor == true
	local f = fila(o.padre, Tema.ALTO_TOQUE)
	f.Name = "Interruptor"
	local etiqueta = Ui.texto({ texto = o.texto, padre = f, truncar = true })
	etiqueta.Size = UDim2.new(1, -92, 1, 0)
	local boton
	boton = Ui.boton({
		texto = "",
		ancho = 80,
		padre = f,
		alPulsar = function()
			local nuevo = not valor
			boton.fijar(nuevo)
			if o.alCambiar then
				o.alCambiar(nuevo)
			end
		end,
	})
	boton.instancia.AnchorPoint = Vector2.new(1, 0.5)
	boton.instancia.Position = UDim2.new(1, 0, 0.5, 0)
	function boton.fijar(v)
		valor = v == true
		boton:fijarTexto(if valor then "On" else "Off")
		boton:fijarEstilo(if valor then "primario" else "secundario")
	end
	boton.fijar(valor)
	local obj = { instancia = f }
	function obj:fijar(v)
		boton.fijar(v)
	end
	function obj:valor()
		return valor
	end
	function obj:destruir()
		boton:destruir()
		f:Destroy()
	end
	return obj
end

-- { texto, valor (0 a 1), alCambiar(numero 0..1), padre }. Se arrastra con mouse o dedo.
function UiControles.deslizador(o)
	local valor = math.clamp(o.valor or 0, 0, 1)
	local f = fila(o.padre, Tema.ALTO_TOQUE + 24)
	f.Name = "Deslizador"
	local etiqueta = Ui.texto({ texto = o.texto, padre = f, truncar = true })
	etiqueta.Size = UDim2.new(1, 0, 0, 22)
	-- Zona de toque de 44 px; la pista visible es fina.
	local zona = Instance.new("TextButton")
	zona.Text = ""
	zona.AutoButtonColor = false
	zona.BackgroundTransparency = 1
	zona.BorderSizePixel = 0
	zona.Position = UDim2.new(0, 0, 0, 24)
	zona.Size = UDim2.new(1, 0, 0, Tema.ALTO_TOQUE)
	zona.SelectionImageObject = Ui.objetoFoco()
	zona.Parent = f
	local pista = Instance.new("Frame")
	pista.BackgroundColor3 = Tema.color.Panel2
	pista.BorderSizePixel = 0
	pista.AnchorPoint = Vector2.new(0, 0.5)
	pista.Position = UDim2.new(0, 10, 0.5, 0)
	pista.Size = UDim2.new(1, -20, 0, 8)
	Ui.esquina(pista)
	pista.Parent = zona
	local relleno = Instance.new("Frame")
	relleno.BorderSizePixel = 0
	relleno.Size = UDim2.fromScale(valor, 1)
	Ui.acentuar(relleno, "BackgroundColor3", false)
	Ui.esquina(relleno)
	relleno.Parent = pista
	local perilla = Instance.new("Frame")
	perilla.BorderSizePixel = 0
	perilla.AnchorPoint = Vector2.new(0.5, 0.5)
	perilla.Size = UDim2.fromOffset(22, 22)
	perilla.Position = UDim2.fromScale(valor, 0.5)
	perilla.BackgroundColor3 = Tema.color.Texto
	Ui.esquina(perilla)
	perilla.Parent = pista

	local function mostrar(v)
		valor = v
		relleno.Size = UDim2.fromScale(v, 1)
		perilla.Position = UDim2.fromScale(v, 0.5)
	end
	local function desdeX(x)
		local ancho = pista.AbsoluteSize.X
		if ancho <= 0 then
			return
		end
		local v = math.clamp((x - pista.AbsolutePosition.X) / ancho, 0, 1)
		v = math.floor(v * 100 + 0.5) / 100
		if v ~= valor then
			mostrar(v)
			if o.alCambiar then
				o.alCambiar(v)
			end
		end
	end

	local arrastrando = false
	local conexiones = {}
	local function esPuntero(input)
		local t = input.UserInputType
		return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
	end
	table.insert(conexiones, zona.InputBegan:Connect(function(input)
		if esPuntero(input) then
			arrastrando = true
			desdeX(input.Position.X)
		end
	end))
	table.insert(conexiones, UserInputService.InputChanged:Connect(function(input)
		if arrastrando and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			desdeX(input.Position.X)
		end
	end))
	table.insert(conexiones, UserInputService.InputEnded:Connect(function(input)
		if esPuntero(input) then
			arrastrando = false
		end
	end))

	local obj = { instancia = f }
	function obj:fijar(v)
		if type(v) == "number" and v == v then
			mostrar(math.clamp(v, 0, 1))
		end
	end
	function obj:valor()
		return valor
	end
	function obj:destruir()
		for _, c in conexiones do
			c:Disconnect()
		end
		f:Destroy()
	end
	return obj
end

-- { opciones = {{id, texto}}, valor = id, alCambiar(id), padre }: una fila de botones, el elegido en el acento.
function UiControles.segmentos(o)
	local opciones = o.opciones or {}
	local valor = o.valor
	local f = fila(o.padre, Tema.ALTO_TOQUE)
	f.Name = "Segmentos"
	local lista = Instance.new("UIListLayout")
	lista.FillDirection = Enum.FillDirection.Horizontal
	lista.Padding = UDim.new(0, 6)
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Parent = f
	local botones = {}
	local n = math.max(#opciones, 1)
	local function pintar()
		for id, b in botones do
			b:fijarEstilo(if id == valor then "primario" else "secundario")
		end
	end
	for i, op in ipairs(opciones) do
		local b = Ui.boton({
			texto = op.texto,
			estilo = "secundario",
			padre = f,
			alPulsar = function()
				if valor ~= op.id then
					valor = op.id
					pintar()
					if o.alCambiar then
						o.alCambiar(op.id)
					end
				end
			end,
		})
		b.instancia.LayoutOrder = i
		b.instancia.Size = UDim2.new(1 / n, -6 * (n - 1) / n, 1, 0)
		botones[op.id] = b
	end
	pintar()
	local obj = { instancia = f }
	function obj:fijar(id)
		valor = id
		pintar()
	end
	function obj:valor()
		return valor
	end
	function obj:destruir()
		for _, b in botones do
			b:destruir()
		end
		f:Destroy()
	end
	return obj
end

-- { titulo, padre, alCerrar? }: hoja casi a pantalla completa que entra deslizando. Poner el contenido en obj.contenido.
function UiControles.hoja(o)
	local abierta = false
	local ultimo = 0
	local f = Instance.new("Frame")
	f.Name = "Hoja"
	f.Visible = false
	-- bajo: pegada abajo y mas baja, para dejar ver el HUD (aire y monedas) arriba.
	local yAbierta = if o.bajo then 0.985 else 0.5
	local yCerrada = if o.bajo then 1.8 else 1.5
	f.AnchorPoint = Vector2.new(0.5, if o.bajo then 1 else 0.5)
	f.Size = UDim2.fromScale(0.94, if o.bajo then 0.66 else 0.9)
	f.Position = UDim2.fromScale(0.5, yCerrada)
	f.BackgroundColor3 = Tema.color.Panel
	f.BorderSizePixel = 0
	Ui.esquina(f, Tema.radio.tarjeta)
	Ui.trazo(f, Tema.color.Borde, 1)

	local titulo = Ui.texto({
		texto = o.titulo, tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = f, truncar = true,
	})
	titulo.Position = UDim2.new(0, 16, 0, 8)
	titulo.Size = UDim2.new(1, -80, 0, 32)

	local obj = { instancia = f }
	local cerrarBtn = Ui.boton({
		texto = "X",
		estilo = "secundario",
		ancho = 44,
		padre = f,
		alPulsar = function()
			obj:cerrar()
		end,
	})
	cerrarBtn.instancia.AnchorPoint = Vector2.new(1, 0)
	cerrarBtn.instancia.Position = UDim2.new(1, -8, 0, 4)

	local contenido = Instance.new("Frame")
	contenido.Name = "Contenido"
	contenido.BackgroundTransparency = 1
	contenido.BorderSizePixel = 0
	contenido.Position = UDim2.new(0, 12, 0, 56)
	contenido.Size = UDim2.new(1, -24, 1, -68)
	contenido.Parent = f
	obj.contenido = contenido
	f.Parent = o.padre

	function obj:abrir()
		if abierta then
			return
		end
		abierta = true
		ultimo += 1
		f.Visible = true
		Ui.tween(f, 0.22, { Position = UDim2.fromScale(0.5, yAbierta) })
	end
	function obj:cerrar()
		if not abierta then
			return
		end
		abierta = false
		ultimo += 1
		local mio = ultimo
		local t = Ui.tween(f, 0.22, { Position = UDim2.fromScale(0.5, yCerrada) })
		local function ocultar()
			if ultimo == mio then
				f.Visible = false
			end
		end
		if t then
			t.Completed:Once(ocultar)
		else
			ocultar()
		end
		if o.alCerrar then
			o.alCerrar()
		end
	end
	function obj:abierta()
		return abierta
	end
	function obj:fijarTitulo(t)
		titulo.Text = t
	end
	function obj:destruir()
		cerrarBtn:destruir()
		f:Destroy()
	end
	return obj
end

-- { padre }: puntito de novedad en pestanas (color Aviso), apagado al empezar.
function UiControles.punto(o)
	local p = Instance.new("Frame")
	p.Name = "Novedad"
	p.BackgroundColor3 = Tema.color.Aviso
	p.BorderSizePixel = 0
	p.Size = UDim2.fromOffset(10, 10)
	p.AnchorPoint = Vector2.new(1, 0)
	p.Position = UDim2.new(1, -6, 0, 6)
	p.Visible = false
	p.ZIndex = 5
	Ui.esquina(p)
	p.Parent = o.padre
	local obj = { instancia = p }
	function obj:fijar(v)
		p.Visible = v == true
	end
	function obj:destruir()
		p:Destroy()
	end
	return obj
end

function UiControles.instalar(ui)
	Ui = ui
	for _, nombre in { "interruptor", "deslizador", "segmentos", "hoja", "punto" } do
		ui[nombre] = UiControles[nombre]
	end
end

return UiControles
