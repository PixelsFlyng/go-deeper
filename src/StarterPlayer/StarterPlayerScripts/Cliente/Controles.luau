--!nonstrict
-- Controles de movimiento: subir (espacio, o el boton Up del celu) y bajar (C, o el boton Down) con una ayuda vertical
-- que solo actua en Y, flotacion neutra, velocidad en tierra y la camara al aparecer. Apuntar y disparar: Apuntar.
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Apuntar = require("./Apuntar")

local Controles = {}

local ACCION_SUBIR = "GoDeeperSubir"
local ACCION_BAJAR = "GoDeeperBajar"
local BOTON = 64 -- px de los botones tactiles (nunca menos de 44)

function Controles.nuevo(ctx)
	local jugador = ctx.jugador
	local espacio, tecla, botonUp, botonDown = false, false, false, false
	local ayuda -- LinearVelocity del personaje actual
	local tactil = UserInputService.TouchEnabled

	local function raiz()
		local pj = jugador.Character
		return pj and pj:FindFirstChild("HumanoidRootPart"), pj and pj:FindFirstChildOfClass("Humanoid")
	end

	-- ---- subir ----
	local function ayudaVertical(activa, velocidad, hrp)
		if not activa then
			if ayuda then
				ayuda.Enabled = false
			end
			return
		end
		if not ayuda or not ayuda.Parent or ayuda.Parent ~= hrp then
			if ayuda then
				ayuda:Destroy()
			end
			local lv = Instance.new("LinearVelocity")
			lv.Name = "AyudaSubida"
			lv.Attachment0 = hrp:FindFirstChild("RootAttachment")
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
			lv.ForceLimitsEnabled = true
			lv.MaxAxesForce = Vector3.new(0, 1e6, 0) -- solo en Y: el nado horizontal queda libre
			lv.Parent = hrp
			ayuda = lv
		end
		ayuda.VectorVelocity = Vector3.new(0, velocidad, 0)
		ayuda.Enabled = true
	end

	-- Los botones valen mientras estan apretados: Begin los prende y cualquier otro estado (End, Cancel) los apaga.
	local function alSubir(_, estado)
		botonUp = estado == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Sink
	end
	local function alBajar(_, estado)
		botonDown = estado == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Sink
	end

	UserInputService.InputBegan:Connect(function(input, procesado)
		if procesado then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space then
			espacio = true
		elseif input.KeyCode == Enum.KeyCode.C then
			tecla = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space then
			espacio = false
		elseif input.KeyCode == Enum.KeyCode.C then
			tecla = false
		end
	end)

	local function ponerBoton(nombre, titulo, pos)
		ContextActionService:SetTitle(nombre, titulo)
		ContextActionService:SetPosition(nombre, pos)
		task.defer(function()
			local b = ContextActionService:GetButton(nombre)
			if b then
				b.Size = UDim2.fromOffset(BOTON, BOTON)
			end
		end)
	end

	if tactil then
		-- Columna encima del boton de salto de Roblox (Up arriba, Down abajo, 12 px entre los dos); el boton de accion
		-- queda a su izquierda y el joystick del otro lado.
		ContextActionService:BindAction(ACCION_SUBIR, alSubir, true)
		ponerBoton(ACCION_SUBIR, "Up", UDim2.new(1, -BOTON - 28, 1, -2 * BOTON - 202))
		ContextActionService:BindAction(ACCION_BAJAR, alBajar, true)
		ponerBoton(ACCION_BAJAR, "Down", UDim2.new(1, -BOTON - 28, 1, -BOTON - 190))
	end

	Apuntar.nuevo(ctx)

	-- Al aparecer, la camara arranca detras del personaje, mirando hacia el pozo de buceo (origen en x/z).
	local function camaraAlAparecer(pj)
		local hrp = pj:WaitForChild("HumanoidRootPart", 10)
		local cam = workspace.CurrentCamera
		if not hrp or not cam then
			return
		end
		task.wait(0.2)
		local p = hrp.Position
		local haciaPozo = Vector3.new(-p.X, 0, -p.Z)
		if haciaPozo.Magnitude < 1 then
			haciaPozo = Vector3.new(0, 0, -1)
		end
		local dir = haciaPozo.Unit
		local foco = p + Vector3.new(0, 2, 0)
		cam.CFrame = CFrame.lookAt(foco - dir * 14 + Vector3.new(0, 5, 0), foco + dir * 10)
	end
	jugador.CharacterAdded:Connect(function(pj)
		task.spawn(camaraAlAparecer, pj)
	end)
	if jugador.Character then
		task.spawn(camaraAlAparecer, jugador.Character)
	end

	RunService.Heartbeat:Connect(function(dt)
		local hrp, hum = raiz()
		if not hrp or not hum or hum.Health <= 0 then
			ayudaVertical(false)
			return
		end
		local eq = ctx.espejo.equipo()
		local alto = hrp.Position.Y
		local bajoElAgua = alto < Mapa.Y_SUPERFICIE - 2
		-- Velocidad a pie: en tierra (por encima de la cubierta, como mira el servidor) velocidadTierra; nadando, velocidad.
		if eq then
			local enTierra = alto > Mapa.CUBIERTA + 1
			local v = if enTierra then (eq.velocidadTierra or eq.velocidad) else eq.velocidad
			if v and hum.WalkSpeed ~= v then
				hum.WalkSpeed = v
			end
		end
		-- Sin Up ni Down, flotacion neutra: la misma restriccion sostiene la velocidad vertical en 0 (el agua no lo empuja
		-- hacia arriba). Se suelta cuando el buzo nada a proposito hacia abajo (se mueve y la camara mira abajo).
		local sube, baja = espacio or botonUp, tecla or botonDown
		local cam = workspace.CurrentCamera
		local mirandoAbajo = cam ~= nil and hum.MoveDirection.Magnitude > 0.1 and cam.CFrame.LookVector.Y < -0.15
		if sube and not baja then
			ayudaVertical(bajoElAgua and eq ~= nil, if eq then eq.velocidadSubida or 16 else 16, hrp)
		elseif baja and not sube then
			ayudaVertical((bajoElAgua or hum:GetState() == Enum.HumanoidStateType.Swimming) and eq ~= nil, -(if eq then eq.velocidad or 16 else 16), hrp)
		else
			ayudaVertical(bajoElAgua and not mirandoAbajo, 0, hrp)
		end
	end)

	return {}
end

return Controles
