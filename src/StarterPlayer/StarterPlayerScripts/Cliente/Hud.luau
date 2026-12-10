--!nonstrict
-- El HUD: SOLO oxigeno, mochila, profundidad y monedas, mas los botones Shop y Settings abajo. Mientras se nada no
-- hay nada mas en pantalla. Con poco aire, la barra cambia de color y late, suena un pulso y aparece la flecha
-- grande hacia la superficie; el sonido es suave y espaciado (C62). Al cruzar de zona cambia el acento de toda la interfaz (fundido corto).
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Ui = require("./Ui")
local Tema = require("./Tema")
local Comun = require("./Paneles/Comun")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Paleta = require("@game/ReplicatedStorage/Compartido/Paleta")
local Oxigeno = require("@game/ReplicatedStorage/Compartido/Buceo/Oxigeno")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")

local Hud = {}

local PASO_SEG = 0.1 -- el HUD se repinta 10 veces por segundo
local ALERTA = 0.4 -- aire a partir del cual avisa
local PISTA_SEG = 120
local ENTRE_BANNERS = 3
-- Sonido de aire (C62): fraccion de aire y segundos entre sonidos. El aviso visual no depende de esto.
local SONIDO_AIRE = {
	{ hasta = 0.10, clave = "aireCritico", cada = 1.5 },
	{ hasta = 0.25, clave = "oxigenoBajo", cada = 4 },
	{ hasta = 0.40, clave = "oxigenoBajo", cada = 6 },
}

local function marco(padre, nombre, ancla, pos, tam)
	local f = Instance.new("Frame")
	f.Name = nombre
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = ancla
	f.Position = pos
	f.Size = tam
	f.Parent = padre
	return f
end

local function circulo(padre, color, lado, pos)
	local c = Instance.new("Frame")
	c.BackgroundColor3 = color
	c.BorderSizePixel = 0
	c.Size = UDim2.fromOffset(lado, lado)
	c.Position = pos
	Ui.esquina(c)
	c.Parent = padre
	return c
end

function Hud.nuevo(ctx)
	local gui = ctx.capas.hud
	local espejo = ctx.espejo
	local inicio = os.clock()

	-- Velo del cambio de zona (debajo de todo lo demas).
	local velo = Instance.new("Frame")
	velo.Name = "Velo"
	velo.BackgroundColor3 = Tema.color.Fondo
	velo.BackgroundTransparency = 1
	velo.BorderSizePixel = 0
	velo.Size = UDim2.fromScale(1, 1)
	velo.Parent = gui

	local raiz = marco(gui, "Hud", Vector2.new(0, 0), UDim2.new(), UDim2.fromScale(1, 1))
	raiz.Visible = false

	-- ----- arriba a la izquierda: aire y mochila -----
	local bloque = marco(raiz, "Aire", Vector2.new(0, 0), UDim2.fromOffset(12, 8), UDim2.fromOffset(250, 84))
	local etAire = Ui.texto({
		texto = "Air", tam = Tema.tam.chico, fuente = Tema.fuente.titulo, color = Tema.color.TextoSuave,
		padre = bloque, truncar = true,
	})
	etAire.Position = UDim2.fromOffset(0, 3)
	etAire.Size = UDim2.fromOffset(40, 18)
	local barra = Ui.barra({ padre = bloque, alto = 14 })
	barra.instancia.Position = UDim2.fromOffset(42, 5)
	barra.instancia.Size = UDim2.fromOffset(200, 14)
	local relleno = barra.instancia.Relleno
	Ui.desacentuar(relleno, "BackgroundColor3")
	relleno.BackgroundColor3 = Tema.color.Oxigeno

	circulo(bloque, Tema.color.TextoSuave, 14, UDim2.fromOffset(0, 33)).Name = "IconoMochila"
	local etMochila = Ui.texto({
		texto = "", tam = Tema.tam.normal, fuente = Tema.fuente.titulo, padre = bloque, truncar = true,
	})
	etMochila.Position = UDim2.fromOffset(22, 30)
	etMochila.Size = UDim2.fromOffset(228, 22)
	local escalaMochila = Instance.new("UIScale")
	escalaMochila.Parent = etMochila

	-- Tesoros que llevas (claves tesoro-*): una gema chica y el numero; solo si hay.
	local filaTesoros = marco(bloque, "Tesoros", Vector2.new(0, 0), UDim2.fromOffset(0, 56), UDim2.fromOffset(250, 22))
	local gema = Instance.new("Frame") -- un rombo: el cuadrado girado
	gema.Name = "IconoTesoro"
	gema.BackgroundColor3 = Tema.color.Tesoro or Tema.color.Moneda
	gema.BorderSizePixel = 0
	gema.Size = UDim2.fromOffset(11, 11)
	gema.Position = UDim2.fromOffset(2, 5)
	gema.Rotation = 45
	gema.Parent = filaTesoros
	local etTesoros = Ui.texto({
		texto = "", tam = Tema.tam.normal, fuente = Tema.fuente.titulo, color = Tema.color.Tesoro or Tema.color.Moneda,
		padre = filaTesoros, truncar = true,
	})
	etTesoros.Position = UDim2.fromOffset(22, 0)
	etTesoros.Size = UDim2.fromOffset(228, 22)
	filaTesoros.Visible = false

	-- ----- arriba al centro: profundidad y zona -----
	local centro = marco(raiz, "Profundidad", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(220, 62))
	local etMetros = Ui.texto({
		texto = "0 m", tam = Tema.tam.titulo, fuente = Tema.fuente.contador, padre = centro, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	etMetros.Size = UDim2.new(1, 0, 0, 36)
	local etZona = Ui.texto({
		texto = "", tam = Tema.tam.chico, fuente = Tema.fuente.titulo, padre = centro, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	etZona.Position = UDim2.fromOffset(0, 38)
	Ui.acentuar(etZona, "TextColor3", false)

	-- ----- arriba a la derecha: monedas -----
	local monedas = marco(raiz, "Monedas", Vector2.new(1, 0), UDim2.new(1, -12, 0, 8), UDim2.fromOffset(170, 30))
	circulo(monedas, Tema.color.Moneda, 18, UDim2.fromOffset(0, 6)).Name = "IconoMoneda"
	local etMonedas = Ui.texto({
		texto = "0", tam = Tema.tam.grande, fuente = Tema.fuente.numero, color = Tema.color.Moneda,
		padre = monedas, truncar = true, alinear = Enum.TextXAlignment.Right,
	})
	etMonedas.Position = UDim2.fromOffset(26, 0)
	etMonedas.Size = UDim2.new(1, -26, 0, 30)

	-- ----- la flecha grande a la superficie (solo con poco aire) -----
	local flecha = marco(raiz, "Flecha", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(200, 120))
	flecha.Visible = false
	local triangulo = Ui.texto({
		texto = "▲", tam = 64, fuente = Tema.fuente.contador, padre = flecha, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	triangulo.Size = UDim2.new(1, 0, 0, 72)
	Ui.acentuar(triangulo, "TextColor3", false)
	local escalaFlecha = Instance.new("UIScale")
	escalaFlecha.Parent = triangulo
	local etFlecha = Ui.texto({
		texto = "Surface", tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = flecha, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	etFlecha.Position = UDim2.fromOffset(0, 74)
	etFlecha.TextStrokeTransparency = 0.5
	etFlecha.TextStrokeColor3 = Tema.color.Fondo

	-- ----- abajo: pista (PC) y botones -----
	local pista = Ui.texto({
		texto = "[Space] up · [C] down · [Click] net / harpoon", tam = Tema.tam.chico, color = Tema.color.TextoSuave,
		padre = raiz, truncar = true, alinear = Enum.TextXAlignment.Center,
	})
	pista.AnchorPoint = Vector2.new(0.5, 1)
	pista.Position = UDim2.new(0.5, 0, 1, -62)
	pista.Size = UDim2.fromOffset(420, 18)
	pista.TextStrokeTransparency = 0.5
	pista.TextStrokeColor3 = Tema.color.Fondo
	pista.Visible = UserInputService.KeyboardEnabled

	local botones = marco(raiz, "Botones", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -10), UDim2.fromOffset(200, Tema.ALTO_TOQUE))
	local orden = Instance.new("UIListLayout")
	orden.FillDirection = Enum.FillDirection.Horizontal
	orden.HorizontalAlignment = Enum.HorizontalAlignment.Center
	orden.Padding = UDim.new(0, 8)
	orden.SortOrder = Enum.SortOrder.LayoutOrder
	orden.Parent = botones
	local function alternar(id)
		return function()
			local p = ctx.paneles
			if not p then
				return
			end
			if p.abierto() == id then
				p.cerrar()
			else
				p.abrir(id)
			end
		end
	end
	Ui.boton({ texto = "Shop", estilo = "secundario", ancho = 84, padre = botones, alPulsar = alternar("tienda") })
	Ui.boton({ texto = "Settings", estilo = "secundario", ancho = 108, padre = botones, alPulsar = alternar("ajustes") })

	-- ----- estado local -----
	local aire = { actual = nil, max = 1 }
	local zona = nil
	local ultimoBanner = 0
	local nivelAviso = 0 -- 0 sin aviso, 1 "low", 2 "surface"
	local proximoSonido = 0
	local fase = nil
	local ocupadoAntes = nil

	local function metrosLocales()
		local personaje = ctx.jugador.Character
		local raizPj = personaje and personaje:FindFirstChild("HumanoidRootPart")
		if raizPj then
			return Mapa.metrosDeY(raizPj.Position.Y)
		end
		local v = espejo.vivo()
		return if v then v.metros else 0
	end

	local function cambiarZona(z)
		Ui.fijarHue(Paleta.matizZona(z))
		if ctx.musica then
			ctx.musica.fijarZona(z)
		end
		if zona ~= nil and os.clock() - ultimoBanner >= ENTRE_BANNERS then
			ultimoBanner = os.clock()
			local def = Zonas.LISTA[z]
			ctx.avisos.banner("Zone " .. z .. ": " .. def.nombre)
			velo.BackgroundTransparency = 0.45
			Ui.tween(velo, 0.6, { BackgroundTransparency = 1 })
		end
		zona = z
	end

	local function pintarMochila(e, eq)
		local ocupado = 0
		for _, n in e.mochila do
			ocupado += n
		end
		local capacidad = if eq then eq.capacidad else 0
		local nTesoros = 0
		for clave, n in e.mochila do
			if string.sub(clave, 1, 7) == "tesoro-" then
				nTesoros += n
			end
		end
		filaTesoros.Visible = nTesoros > 0
		etTesoros.Text = "Treasure " .. nTesoros
		local llena = capacidad > 0 and ocupado >= capacidad
		etMochila.Text = "Backpack " .. ocupado .. "/" .. capacidad .. (if llena then " · Full" else "")
		etMochila.TextColor3 = if llena then Tema.color.OxigenoBajo else Tema.color.Texto
		if ocupadoAntes and ocupado > ocupadoAntes then
			escalaMochila.Scale = 1.15
			Ui.tween(escalaMochila, 0.2, { Scale = 1 })
		end
		ocupadoAntes = ocupado
	end

	local function pintar(dt)
		local e = espejo.estado()
		if not e then
			return
		end
		local m = metrosLocales()
		local entero = math.floor(m)
		etMetros.Text = Comun.fmt(entero) .. " m"
		local z = Zonas.deMetros(m)
		if z ~= zona then
			cambiarZona(z)
		end
		etZona.Text = "Zone " .. z .. " · " .. Zonas.LISTA[z].nombre
		etMonedas.Text = Comun.fmt(e.monedas)
		pintarMochila(e, espejo.equipo())

		-- Aire: se interpola entre parches con la misma cuenta que el servidor y la hondura de este cliente.
		if aire.actual then
			aire.actual = Oxigeno.paso(aire.actual, m, dt, aire.max)
		end
		local f = if aire.actual then Oxigeno.fraccion(aire.actual, aire.max) else 1
		local enAgua = m > 2
		barra.instancia.Visible = enAgua or f < 0.999
		etAire.Visible = barra.instancia.Visible
		barra:fijar(f)
		local critico = f <= Oxigeno.BAJO
		local bajo = f <= ALERTA
		local texto = math.floor(f * 100 + 0.5) .. "%"
		barra:fijarTexto(if bajo then "! " .. texto else texto)
		relleno.BackgroundColor3 = if critico then Tema.color.OxigenoCritico elseif bajo then Tema.color.OxigenoBajo else Tema.color.Oxigeno

		-- Late (0,6 s) y flecha, solo si hay movimiento y el aire esta critico en el agua.
		local latido = critico and enAgua
		local nuevaFase = latido and os.clock() % 1.2 < 0.6
		if nuevaFase ~= fase then
			fase = nuevaFase
			local late = latido and not Ui.movimientoReducido()
			Ui.tween(relleno, 0.3, { BackgroundTransparency = if late and nuevaFase then 0.55 else 0 })
			Ui.tween(escalaFlecha, 0.3, { Scale = if late and nuevaFase then 1.1 else 1 })
		end
		flecha.Visible = latido
		if latido then
			-- Hacia donde queda "arriba" en la pantalla segun la camara.
			local cam = workspace.CurrentCamera
			if cam then
				local v = cam.CFrame:VectorToObjectSpace(Vector3.yAxis)
				if v.X * v.X + v.Y * v.Y > 0.01 then
					triangulo.Rotation = math.deg(math.atan2(v.X, v.Y))
				end
			end
		end
		etFlecha.Text = "Surface · " .. Comun.fmt(math.ceil(m)) .. " m"

		-- Sonido y avisos de aire.
		local nivel = if latido then 2 elseif bajo and enAgua then 1 else 0
		if nivel > nivelAviso then
			ctx.avisos.toast(if nivel == 2 then "Head to the surface!" else "Air is getting low!", "aviso")
		end
		nivelAviso = nivel
		local sonido = nil
		if enAgua then
			for _, s in SONIDO_AIRE do -- de la mas grave a la mas suave: la primera que alcanza
				if f <= s.hasta then
					sonido = s
					break
				end
			end
		end
		if sonido and os.clock() >= proximoSonido then
			proximoSonido = os.clock() + sonido.cada
			ctx.sonido.reproducir(sonido.clave)
		end
		pista.Visible = pista.Visible and os.clock() - inicio < PISTA_SEG
	end

	espejo.alVivo(function(v)
		aire.actual, aire.max = v.oxigeno, v.oxigenoMax
	end)
	espejo.alTodo(function()
		raiz.Visible = true
	end)

	local acum = 0
	RunService.Heartbeat:Connect(function(dt)
		acum += dt
		if acum < PASO_SEG or not raiz.Visible then
			return
		end
		local paso = acum
		acum = 0
		local ok = pcall(pintar, paso)
		if not ok then
			warn("[GoDeeper] hud-error")
		end
	end)

	return {}
end

return Hud
