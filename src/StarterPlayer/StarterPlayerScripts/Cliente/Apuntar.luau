--!nonstrict
-- Apuntar y disparar. En el ring, sin haber vencido al jefe, el arpon siempre se puede tirar (clic o toque en cualquier
-- lado, o el boton "Harpoon"; mantener apretado repite cada `cadencia`). Fuera del ring: clic sobre una criatura o el
-- boton "Net" con la mas cercana. El servidor valida todo otra vez: aca solo se pide.
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local CriaturasVista = require("./CriaturasVista")

local Apuntar = {}

local ACCION_PEDIR = "GoDeeperAccion"
local BOTON = 64 -- px de los botones tactiles
local HOLGURA = 3 -- studs de tolerancia sobre el alcance de la red (el servidor tiene la misma)
local HOLGURA_ARPON = 0 -- el servidor corta en alcanceArpon justo
local REVISAR_SEG = 0.1
local ANGULO_COS = 0.5 -- cos 60 grados: "adelante" para el clic

local function radioDe(idJefe)
	for _, j in Jefes.LISTA do
		if j.id == idJefe then
			return (j.tamano or 0) / 2
		end
	end
	return 0
end

function Apuntar.nuevo(ctx)
	local jugador = ctx.jugador
	local tactil = UserInputService.TouchEnabled
	local mar = nil
	local objetivo = { tipo = nil, id = nil } -- lo que el boton contextual hace ahora
	local mantenido = false
	local proximo = 0
	local acumulado = 0

	local function raiz()
		local pj = jugador.Character
		return pj and pj:FindFirstChild("HumanoidRootPart")
	end

	local function enviar(tipo, id)
		if tipo and id then
			ctx.red.accion(tipo, id)
		end
	end

	local function vencido(idJefe)
		local e = ctx.espejo.estado()
		return e ~= nil and e.jefes ~= nil and e.jefes[idJefe] == true
	end

	-- El jefe del ring en que esta el jugador, si hay uno que pelear: parte, zona y distancia al borde.
	local function jefeAlcance(pos)
		local v = ctx.espejo.vivo()
		local eq = ctx.espejo.equipo()
		local zona = v and v.anillo or 0
		local carpeta = mar and mar:FindFirstChild(Mapa.CARPETAS.jefes)
		local p = zona ~= 0 and carpeta and carpeta:FindFirstChild("Jefe" .. zona)
		if not p or not eq or vencido(p:GetAttribute("JefeId") or "") then
			return nil
		end
		local d = (p.Position - pos).Magnitude - radioDe(p:GetAttribute("JefeId"))
		if d > (eq.alcanceArpon or 0) + HOLGURA_ARPON then
			return nil
		end
		return p, zona
	end

	-- Lo que se puede hacer ahora desde `pos`: arpon al jefe del ring, o red a la criatura mas cercana.
	local function buscar(pos)
		local eq = ctx.espejo.equipo()
		if not eq or not mar then
			return nil, nil
		end
		local ring = ctx.espejo.vivo()
		if ring and ring.anillo ~= 0 then
			local _, zona = jefeAlcance(pos)
			if zona then
				return "arpon", zona
			end
		end
		local lista = mar:FindFirstChild(Mapa.CARPETAS.criaturas)
		if not lista then
			return nil, nil
		end
		local ahora = workspace:GetServerTimeNow()
		local mejor, mejorD
		for _, a in lista:GetChildren() do
			if (a:GetAttribute("Captor") or 0) == 0 then
				local p = CriaturasVista.posicion(a, ahora)
				if p then
					local d = (p - pos).Magnitude
					if d <= (eq.alcanceRed or 0) + HOLGURA and (not mejorD or d < mejorD) then
						mejor, mejorD = a:GetAttribute("Id"), d
					end
				end
			end
		end
		if mejor then
			return "red", mejor
		end
		return nil, nil
	end

	-- Dispara el arpon si el jefe esta a alcance y, con `adelante`, a menos de 60 grados de la camara. Devuelve si pidio.
	local function arponazo(adelante)
		local hrp, cam = raiz(), workspace.CurrentCamera
		if not hrp or not cam then
			return false
		end
		local p, zona = jefeAlcance(hrp.Position)
		if not p then
			return false
		end
		if adelante then
			local haciaJefe = p.Position - cam.CFrame.Position
			if haciaJefe.Magnitude > 0.1 and cam.CFrame.LookVector:Dot(haciaJefe.Unit) < ANGULO_COS then
				return false
			end
		end
		enviar("arpon", zona)
		local eq = ctx.espejo.equipo()
		proximo = os.clock() + math.max(0.1, (eq and eq.cadencia) or 1)
		return true
	end

	-- ---- boton contextual del celu: aparece solo cuando hay algo que hacer ----
	local function alPedir(_, estado)
		if estado == Enum.UserInputState.Begin then
			if objetivo.tipo == "arpon" then
				mantenido = true
				if not arponazo(false) then
					mantenido = false
				end
			else
				enviar(objetivo.tipo, objetivo.id)
			end
		else
			mantenido = false
		end
		return Enum.ContextActionResult.Sink
	end

	local function actualizarBoton(tipo, id)
		if tipo == objetivo.tipo then
			objetivo.id = id
			return
		end
		if objetivo.tipo and tactil then
			ContextActionService:UnbindAction(ACCION_PEDIR)
		end
		objetivo.tipo, objetivo.id = tipo, id
		if tipo and tactil then
			ContextActionService:BindAction(ACCION_PEDIR, alPedir, true)
			ContextActionService:SetTitle(ACCION_PEDIR, if tipo == "arpon" then "Harpoon" else "Net")
			ContextActionService:SetPosition(ACCION_PEDIR, UDim2.new(1, -2 * BOTON - 48, 1, -BOTON - 110))
			task.defer(function()
				local b = ContextActionService:GetButton(ACCION_PEDIR)
				if b then
					b.Size = UDim2.fromOffset(BOTON, BOTON)
				end
			end)
		end
	end

	-- ---- clic o toque ----
	UserInputService.InputBegan:Connect(function(input, procesado)
		local t = input.UserInputType
		if procesado or (t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch) then
			return
		end
		local hrp, cam = raiz(), workspace.CurrentCamera
		local eq = ctx.espejo.equipo()
		if not cam or not hrp or not eq then
			return
		end
		local v = ctx.espejo.vivo()
		if v and v.anillo ~= 0 and jefeAlcance(hrp.Position) then
			mantenido = arponazo(true)
			return
		end
		-- Fuera del ring: un rayo desde la camara y se mira el atributo `Id` de la pieza tocada.
		local rayo = cam:ViewportPointToRay(input.Position.X, input.Position.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { jugador.Character }
		params.IgnoreWater = true
		local r = workspace:Raycast(rayo.Origin, rayo.Direction * 400, params)
		local pieza = r and r.Instance
		local id = pieza and pieza:GetAttribute("Id")
		if id and (pieza.Position - hrp.Position).Magnitude <= (eq.alcanceRed or 0) + HOLGURA then
			enviar("red", id)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			mantenido = false
		end
	end)

	task.spawn(function()
		mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
	end)

	RunService.Heartbeat:Connect(function(dt)
		local hrp = raiz()
		if not hrp then
			return
		end
		if mantenido and os.clock() >= proximo and not arponazo(false) then
			mantenido = false
		end
		acumulado += dt
		if acumulado >= REVISAR_SEG then
			acumulado = 0
			local tipo, id = nil, nil
			if hrp.Position.Y < Mapa.Y_SUPERFICIE - 2 then
				tipo, id = buscar(hrp.Position)
			end
			actualizarBoton(tipo, id)
		end
	end)

	return {}
end

return Apuntar
