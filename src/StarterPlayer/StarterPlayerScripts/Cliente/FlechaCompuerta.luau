--!nonstrict
-- La flecha "▼" en el mundo que muestra por donde se baja despues de abrirse una compuerta (C57): en el
-- centro del pozo, 20 studs debajo de la compuerta. Dura 25 s o hasta que el jugador pasa por debajo.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Tema = require("./Tema")

local FlechaCompuerta = {}

local DURACION = 25
local DEBAJO = 20 -- studs bajo la compuerta
local actual = nil -- { parte, token }: una sola flecha a la vez

local function quitar()
	if actual then
		actual.token.vivo = false
		actual.parte:Destroy()
		actual = nil
	end
end

-- zona = indice del jefe vencido. En la ultima zona no hay nada mas abajo: sin flecha.
function FlechaCompuerta.mostrar(ctx, zona)
	local def = if type(zona) == "number" then Zonas.LISTA[zona] else nil
	quitar()
	if def == nil or Zonas.LISTA[zona + 1] == nil then
		return
	end
	local y = Mapa.yDeMetros(def.hasta) - DEBAJO

	local parte = Instance.new("Part")
	parte.Name = "FlechaCompuerta"
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanQuery = false
	parte.CanTouch = false
	parte.Transparency = 1
	parte.Size = Vector3.new(1, 1, 1)
	parte.Position = Vector3.new(0, y, 0)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(80, 80)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = parte
	gui.Parent = parte

	local flecha = Instance.new("TextLabel")
	flecha.BackgroundTransparency = 1
	flecha.Size = UDim2.fromScale(1, 1)
	flecha.Text = "▼"
	flecha.TextScaled = true
	flecha.TextColor3 = Tema.color.Moneda
	flecha.TextStrokeColor3 = Tema.color.Fondo
	flecha.TextStrokeTransparency = 0.2
	flecha.Font = Enum.Font.GothamBold
	flecha.Parent = gui

	parte.Parent = workspace
	local token = { vivo = true }
	actual = { parte = parte, token = token }

	task.spawn(function()
		local t = 0
		while token.vivo and t < DURACION do
			if not ctx.ui.movimientoReducido() then
				gui.StudsOffset = Vector3.new(0, math.sin(t * 4) * 1.5, 0) -- sube y baja para llamar la atencion
			end
			local personaje = ctx.jugador.Character
			local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
			if raiz and raiz.Position.Y < y then
				break
			end
			t += 0.1
			task.wait(0.1)
		end
		if actual and actual.token == token then
			quitar()
		end
	end)
end

function FlechaCompuerta.quitar()
	quitar()
end

return FlechaCompuerta
