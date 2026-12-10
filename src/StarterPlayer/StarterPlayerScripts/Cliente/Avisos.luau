--!nonstrict
-- ctx.avisos: toasts (arriba, bajo la cabecera), banner de zona/capa (2 s) y confirmacion.
-- Todo texto llega ya en ingles y se muestra tal cual en un TextLabel (nunca TextBox).
local Ui = require("./Ui")
local Tema = require("./Tema")

local Avisos = {}

local MAX_TOASTS = 3
local DURACION_TOAST = 2.5
local DURACION_BANNER = 2
local MAX_COLA_BANNER = 3

local COLORES = {
	ok = "Ok", aviso = "Aviso", error = "Peligro", peligro = "Peligro", logro = "Luz", rareza = "Rareza",
	info = "Texto",
}

function Avisos.nuevo(ctx)
	local gui = ctx.capas.avisos
	local avisos = {}

	-- ----- toasts -----
	local pila = Instance.new("Frame")
	pila.Name = "Toasts"
	pila.BackgroundTransparency = 1
	pila.AnchorPoint = Vector2.new(0.5, 0)
	pila.Position = UDim2.new(0.5, 0, 0, 176) -- debajo de la profundidad y de la guia
	pila.Size = UDim2.new(0, 420, 0, 0)
	pila.AutomaticSize = Enum.AutomaticSize.Y
	pila.Parent = gui
	local lista = Instance.new("UIListLayout")
	lista.Padding = UDim.new(0, 6)
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lista.Parent = pila
	local contador = 0
	local vivos = {}

	-- duracion (s, opcional): los consejos duran mas que un aviso comun.
	-- clave (opcional): un aviso nuevo con la misma clave reemplaza al anterior en vez de apilarse.
	function avisos.toast(texto, tipo, duracion, clave)
		if type(texto) ~= "string" or texto == "" then
			return
		end
		contador += 1
		if clave then
			for i = #vivos, 1, -1 do
				if vivos[i]:GetAttribute("clave") == clave then
					vivos[i]:Destroy()
					table.remove(vivos, i)
				end
			end
		end
		local marco = Instance.new("Frame")
		marco:SetAttribute("clave", clave)
		marco.BackgroundColor3 = Tema.color.Panel
		marco.BackgroundTransparency = 1
		marco.BorderSizePixel = 0
		marco.AutomaticSize = Enum.AutomaticSize.XY
		marco.Size = UDim2.new(0, 0, 0, 36)
		marco.LayoutOrder = contador
		Ui.esquina(marco, 18)
		local borde = Ui.trazo(marco, Tema.color[COLORES[tipo] or "Borde"], 1)
		borde.Transparency = 1
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.PaddingTop = UDim.new(0, 6)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = marco
		local l = Ui.texto({ texto = string.sub(texto, 1, 120), tam = Tema.tam.normal, color = Tema.color[COLORES[tipo] or "Texto"], padre = marco })
		l.AutomaticSize = Enum.AutomaticSize.XY
		l.Size = UDim2.new(0, 0, 0, 0)
		l.TextWrapped = false
		l.TextTransparency = 1
		marco.Parent = pila
		table.insert(vivos, marco)
		if #vivos > MAX_TOASTS then
			local viejo = table.remove(vivos, 1)
			viejo:Destroy()
		end
		Ui.tween(marco, 0.22, { BackgroundTransparency = 0.1 })
		Ui.tween(borde, 0.22, { Transparency = 0 })
		Ui.tween(l, 0.22, { TextTransparency = 0 })
		task.delay(if type(duracion) == "number" then math.clamp(duracion, 1, 8) else DURACION_TOAST, function()
			if not marco.Parent then
				return
			end
			Ui.tween(marco, 0.22, { BackgroundTransparency = 1 })
			Ui.tween(borde, 0.22, { Transparency = 1 })
			Ui.tween(l, 0.22, { TextTransparency = 1 })
			task.delay(0.25, function()
				local i = table.find(vivos, marco)
				if i then
					table.remove(vivos, i)
				end
				marco:Destroy()
			end)
		end)
	end

	-- ----- banner (de a uno; los demas esperan) -----
	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.BackgroundTransparency = 1
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.new(0.5, 0, 0.26, 0)
	banner.Size = UDim2.new(0, 560, 0, 90)
	banner.Visible = false
	banner.Parent = gui
	local bTitulo = Ui.texto({ texto = "", tam = Tema.tam.titulo, fuente = Tema.fuente.titulo, alinear = Enum.TextXAlignment.Center, padre = banner })
	bTitulo.Size = UDim2.new(1, 0, 0, 40)
	bTitulo.AutomaticSize = Enum.AutomaticSize.None
	bTitulo.TextStrokeTransparency = 0.4
	bTitulo.TextStrokeColor3 = Tema.color.Fondo
	local bSub = Ui.texto({ texto = "", tam = Tema.tam.normal, color = Tema.color.TextoSuave, alinear = Enum.TextXAlignment.Center, padre = banner })
	bSub.Position = UDim2.new(0, 0, 0, 44)
	bSub.Size = UDim2.new(1, 0, 0, 24)
	bSub.AutomaticSize = Enum.AutomaticSize.None
	bSub.TextStrokeTransparency = 0.5
	bSub.TextStrokeColor3 = Tema.color.Fondo
	local cola, mostrando = {}, false

	local function siguiente()
		local item = table.remove(cola, 1)
		if not item then
			mostrando = false
			banner.Visible = false
			return
		end
		mostrando = true
		bTitulo.Text = item[1]
		bSub.Text = item[2] or ""
		Ui.acentuar(bTitulo, "TextColor3", false)
		bTitulo.TextTransparency = 1
		bSub.TextTransparency = 1
		banner.Visible = true
		Ui.tween(bTitulo, 0.22, { TextTransparency = 0 })
		Ui.tween(bSub, 0.22, { TextTransparency = 0 })
		task.delay(DURACION_BANNER, function()
			Ui.tween(bTitulo, 0.22, { TextTransparency = 1 })
			Ui.tween(bSub, 0.22, { TextTransparency = 1 })
			task.delay(0.25, siguiente)
		end)
	end

	function avisos.banner(titulo, sub)
		if type(titulo) ~= "string" or #cola >= MAX_COLA_BANNER then
			return
		end
		table.insert(cola, { string.sub(titulo, 1, 60), if type(sub) == "string" then string.sub(sub, 1, 90) else nil })
		if not mostrando then
			siguiente()
		end
	end

	-- ----- confirmacion -----
	local modal = Instance.new("Frame")
	modal.Name = "Confirmar"
	modal.BackgroundColor3 = Tema.color.Fondo
	modal.BackgroundTransparency = 0.35
	modal.BorderSizePixel = 0
	modal.Size = UDim2.fromScale(1, 1)
	modal.Active = true -- se come los toques: no llegan al orbe
	modal.Visible = false
	modal.ZIndex = 5
	modal.Parent = gui
	local tarjeta = Ui.tarjeta({ padre = modal })
	tarjeta.AnchorPoint = Vector2.new(0.5, 0.5)
	tarjeta.Position = UDim2.fromScale(0.5, 0.5)
	tarjeta.Size = UDim2.new(0, 440, 0, 0)
	local relleno = Instance.new("UIPadding")
	relleno.PaddingTop = UDim.new(0, 16)
	relleno.PaddingBottom = UDim.new(0, 16)
	relleno.PaddingLeft = UDim.new(0, 16)
	relleno.PaddingRight = UDim.new(0, 16)
	relleno.Parent = tarjeta
	local orden = Instance.new("UIListLayout")
	orden.Padding = UDim.new(0, 12)
	orden.SortOrder = Enum.SortOrder.LayoutOrder
	orden.Parent = tarjeta
	local cTexto = Ui.texto({ texto = "", tam = Tema.tam.normal, padre = tarjeta })
	cTexto.LayoutOrder = 1
	local filaBotones = Instance.new("Frame")
	filaBotones.BackgroundTransparency = 1
	filaBotones.Size = UDim2.new(1, 0, 0, Tema.ALTO_TOQUE)
	filaBotones.LayoutOrder = 2
	filaBotones.Parent = tarjeta
	local alResponder = nil
	local function responder(si)
		local f = alResponder
		alResponder = nil
		modal.Visible = false
		if f then
			f(si)
		end
	end
	local bSi = Ui.boton({ texto = "OK", padre = filaBotones, alPulsar = function() responder(true) end })
	bSi.instancia.Size = UDim2.new(0.5, -6, 1, 0)
	local bNo = Ui.boton({ texto = "Cancel", estilo = "secundario", padre = filaBotones, alPulsar = function() responder(false) end })
	bNo.instancia.Size = UDim2.new(0.5, -6, 1, 0)
	bNo.instancia.Position = UDim2.new(0.5, 6, 0, 0)

	function avisos.confirmar(texto, textoSi, textoNo, alResp)
		if alResponder then
			responder(false)
		end
		cTexto.Text = tostring(texto or "")
		bSi:fijarTexto(textoSi or "OK")
		bNo:fijarTexto(textoNo or "Cancel")
		alResponder = alResp
		modal.Visible = true
	end

	return avisos
end

return Avisos
