--!nonstrict
-- Pantallas completas: carga, error de carga (con "Retry"), "Connection lost" y los avisos del servidor
-- (Protocolo.AVISOS). Todo texto es fijo y en ingles.
local Ui = require("./Ui")
local Tema = require("./Tema")

local Pantallas = {}

function Pantallas.nuevo(ctx)
	local obj = {}
	local gui = ctx.capas.pantallas

	-- Un marco que cubre todo y se come los toques.
	local function cubrir(color, transparencia)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = color
		f.BackgroundTransparency = transparencia
		f.BorderSizePixel = 0
		f.Size = UDim2.fromScale(1, 1)
		f.Active = true
		f.Visible = false
		f.Parent = gui
		return f
	end

	-- Tarjeta centrada con lista vertical; devuelve la tarjeta.
	local function tarjetaCentral(padre, ancho)
		local t = Ui.tarjeta({ padre = padre })
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.Size = UDim2.new(0, ancho or 440, 0, 0)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 16), UDim.new(0, 16)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
		pad.Parent = t
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 10)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = t
		return t
	end

	local function linea(padre, texto, orden, color, tam)
		local l = Ui.texto({ texto = texto, tam = tam or Tema.tam.normal, color = color, padre = padre })
		l.LayoutOrder = orden
		return l
	end

	-- ----- carga -----
	local carga = cubrir(Tema.color.Fondo, 0)
	local cTitulo = Ui.texto({
		texto = "Go Deeper", tam = Tema.tam.titulo, fuente = Tema.fuente.titulo,
		alinear = Enum.TextXAlignment.Center, padre = carga,
	})
	cTitulo.AnchorPoint = Vector2.new(0.5, 0.5)
	cTitulo.Position = UDim2.fromScale(0.5, 0.44)
	cTitulo.Size = UDim2.fromOffset(360, 44)
	cTitulo.AutomaticSize = Enum.AutomaticSize.None
	Ui.acentuar(cTitulo, "TextColor3", false)
	local cSub = Ui.texto({
		texto = "Waking the sea...", tam = Tema.tam.normal, color = Tema.color.TextoSuave,
		alinear = Enum.TextXAlignment.Center, padre = carga,
	})
	cSub.AnchorPoint = Vector2.new(0.5, 0.5)
	cSub.Position = UDim2.fromScale(0.5, 0.54)
	cSub.Size = UDim2.fromOffset(360, 24)
	cSub.AutomaticSize = Enum.AutomaticSize.None
	carga.Visible = true
	task.spawn(function()
		local bajo = true
		while carga.Visible do
			Ui.tween(cTitulo, 1.5, { TextTransparency = if bajo then 0.4 else 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			bajo = not bajo
			task.wait(1.5)
		end
	end)

	-- ----- error de carga -----
	local falla = cubrir(Tema.color.Fondo, 0.2)
	local fTarjeta = tarjetaCentral(falla, 460)
	Ui.trazo(fTarjeta, Tema.color.Peligro, 2)
	linea(fTarjeta, "We couldn't load your save. Your progress is safe and nothing was overwritten.", 1, Tema.color.Peligro)
	local reintentar = Ui.boton({
		texto = "Retry", padre = fTarjeta,
		alPulsar = function()
			falla.Visible = false
			carga.Visible = true
			ctx.red.pedir("reintentarCarga")
		end,
	})
	reintentar.instancia.LayoutOrder = 2

	-- ----- conexion perdida -----
	local perdida = cubrir(Tema.color.Fondo, 0.3)
	linea(tarjetaCentral(perdida, 420), "Connection lost. Rejoin to keep playing.", 1, Tema.color.Peligro, Tema.tam.grande)

	-- ----- eventos -----
	ctx.espejo.alTodo(function()
		carga.Visible = false
		falla.Visible = false
	end)

	-- "Saved." chico y discreto, en la esquina, 1,5 s.
	local guardado = Ui.texto({
		texto = "Saved.", tam = Tema.tam.chico, color = Tema.color.TextoSuave,
		alinear = Enum.TextXAlignment.Right, padre = gui,
	})
	guardado.Name = "Guardado"
	guardado.AutomaticSize = Enum.AutomaticSize.None
	guardado.AnchorPoint = Vector2.new(1, 1)
	guardado.Position = UDim2.new(1, -14, 1, -10)
	guardado.Size = UDim2.fromOffset(80, 16)
	guardado.Visible = false
	local ultimoGuardado = 0

	ctx.espejo.alAviso(function(clave)
		if clave == "guardado" then
			ultimoGuardado += 1
			local mio = ultimoGuardado
			guardado.Visible = true
			task.delay(1.5, function()
				if mio == ultimoGuardado then
					guardado.Visible = false
				end
			end)
		elseif clave == "cargando" then
			carga.Visible = true
		elseif clave == "carga-fallida" then
			carga.Visible = false
			falla.Visible = true
		elseif clave == "studio-sin-guardar" then
			ctx.avisos.toast("Studio test: progress is not saved.", "aviso")
		elseif clave == "sesion-perdida" then
			perdida.Visible = true
		elseif clave == "compra-pendiente" then
			ctx.avisos.toast("We'll finish this for you in a moment.", "aviso")
		end
	end)

	-- Desconexion: el cliente pierde su ClientReplicator (hijo de NetworkClient).
	-- No se usa GuiService.ErrorMessageChanged: es solo para scripts de Roblox y su Connect corta el arranque.
	local ok = pcall(function()
		game:GetService("NetworkClient").ChildRemoved:Connect(function()
			perdida.Visible = true
		end)
	end)
	if not ok then
		warn("[GoDeeper] pantallas-sin-aviso-de-conexion")
	end

	return obj
end

return Pantallas
