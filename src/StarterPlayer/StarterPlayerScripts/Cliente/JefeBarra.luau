--!nonstrict
-- Barra de vida grande del jefe, arriba al centro, mientras el jugador esta en su ring y todavia no lo venció.
-- Baja suave (con un tramo atrasado más claro) y titila al recibir daño. Lee los atributos de la pieza de golpe del servidor.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")

local JefeBarra = {}

local ANCHO_MAX = 520 -- px
local RETRASO = 0.4 -- s hasta que el tramo atrasado alcanza a la vida

function JefeBarra.nuevo(ctx)
	local Ui, Tema = ctx.ui, ctx.tema
	local barra = {}
	local servidor

	local marco = Instance.new("Frame")
	marco.Name = "JefeBarra"
	marco.AnchorPoint = Vector2.new(0.5, 0)
	marco.Position = UDim2.new(0.5, 0, 0, 78) -- debajo del bloque de profundidad del HUD
	local tactil = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	marco.Size = UDim2.new(if tactil then 0.7 else 0.9, 0, 0, 62)
	marco.BackgroundTransparency = 1
	marco.Visible = false
	local tope = Instance.new("UISizeConstraint")
	tope.MaxSize = Vector2.new(ANCHO_MAX, 62)
	tope.Parent = marco

	local nombre = Ui.texto({
		texto = "", tam = 22, color = Tema.color.Texto, fuente = Tema.fuente.titulo,
		alinear = Enum.TextXAlignment.Center, truncar = true, padre = marco,
	})
	nombre.Name = "Nombre"
	nombre.BackgroundTransparency = 0.15 -- sin fondo el nombre no se lee contra el agua clara de la zona 1
	nombre.BackgroundColor3 = Tema.color.Panel
	nombre.BorderSizePixel = 0
	nombre.AnchorPoint = Vector2.new(0.5, 0)
	nombre.Position = UDim2.fromScale(0.5, 0)
	nombre.AutomaticSize = Enum.AutomaticSize.X
	nombre.Size = UDim2.new(0, 0, 0, 30)
	local relleno0 = Instance.new("UIPadding")
	relleno0.PaddingLeft, relleno0.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	relleno0.Parent = nombre
	Ui.esquina(nombre, 6)

	local pista = Instance.new("Frame")
	pista.Name = "Pista"
	pista.Position = UDim2.new(0, 0, 0, 36)
	pista.Size = UDim2.new(1, 0, 0, 20)
	pista.BackgroundColor3 = Tema.color.Panel2
	pista.BorderSizePixel = 0
	pista.Parent = marco
	Ui.esquina(pista, 6)
	local trazo = Ui.trazo(pista, Tema.color.Texto, 2)
	trazo.Transparency = 0.6

	local rastro = Instance.new("Frame") -- el tramo de vida que se acaba de perder
	rastro.Name = "Rastro"
	rastro.Size = UDim2.fromScale(1, 1)
	rastro.BackgroundColor3 = Tema.color.Texto
	rastro.BackgroundTransparency = 0.4
	rastro.BorderSizePixel = 0
	rastro.Parent = pista
	Ui.esquina(rastro, 6)
	local vida = Instance.new("Frame")
	vida.Name = "Vida"
	vida.Size = UDim2.fromScale(1, 1)
	vida.BackgroundColor3 = Tema.color.Peligro
	vida.BorderSizePixel = 0
	vida.Parent = pista
	Ui.esquina(vida, 6)
	local cifras = Ui.texto({
		texto = "", tam = 14, color = Tema.color.Texto, fuente = Tema.fuente.numero,
		alinear = Enum.TextXAlignment.Center, truncar = true, padre = pista,
	})
	cifras.Name = "Cifras"
	cifras.ZIndex = 3
	cifras.Size = UDim2.fromScale(1, 1)
	cifras.TextStrokeTransparency = 0.5
	cifras.TextStrokeColor3 = Tema.color.Fondo
	marco.Parent = ctx.capas.hud

	local v = { zona = 0, vida = 1, rastro = 1, danio = 0, titila = 0 }

	local function pieza(zona)
		local p = servidor and servidor:FindFirstChild("Jefe" .. zona)
		return if p and p:IsA("BasePart") then p else nil
	end

	local function actualizar(dt)
		local estado = ctx.espejo.estado()
		local viv = ctx.espejo.vivo()
		local zona = viv and viv.anillo or 0
		local p = if type(zona) == "number" and zona > 0 then pieza(zona) else nil
		local def = p and Jefes.porId[p:GetAttribute("JefeId") or ""]
		if not def or not estado or (estado.jefes and estado.jefes[def.id] == true) then
			marco.Visible = false
			v.zona = 0
			return
		end
		local max = math.max(p:GetAttribute("VidaMax") or 1, 1)
		local actual = math.clamp((p:GetAttribute("Vida") or max) / max, 0, 1)
		if v.zona ~= zona then -- recien entro al ring: sin animacion
			v.zona = zona
			v.vida, v.rastro = actual, actual
		end
		marco.Visible = true
		if actual < v.vida - 0.0005 then
			v.danio = os.clock()
			v.titila = os.clock() + 0.12
		end
		v.vida = actual
		if os.clock() - v.danio > RETRASO then
			v.rastro = math.max(actual, v.rastro - (v.rastro - actual) * math.min(1, dt * 4))
		end
		if actual > v.rastro then
			v.rastro = actual
		end
		local mostrada = v.vida
		vida.Size = UDim2.fromScale(mostrada, 1)
		rastro.Size = UDim2.fromScale(v.rastro, 1)
		vida.BackgroundColor3 = if os.clock() < v.titila and not Ui.movimientoReducido() then Tema.color.Texto else Tema.color.Peligro
		local n = p:GetAttribute("Peleando") or 0
		nombre.Text = string.upper(def.nombre) .. (if n > 1 then ` x{n}` else "")
		cifras.Text = `{math.ceil(actual * max)} / {math.ceil(max)}`
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		servidor = mar and mar:WaitForChild(Mapa.CARPETAS.jefes, 60)
	end)
	local fallas = 0
	RunService.RenderStepped:Connect(function(dt)
		if not pcall(actualizar, dt) then
			fallas += 1
			if fallas == 1 then
				warn("[GoDeeper] jefe-barra-error")
			end
		end
	end)

	return barra
end

return JefeBarra
