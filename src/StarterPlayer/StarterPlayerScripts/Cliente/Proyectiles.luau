--!nonstrict
-- Arpones y torpedos que viajan hasta el jefe, con su estela, su explosion y el numero de dano. Dibuja los mensajes `Fx` del
-- servidor (solo servidor -> clientes, ya con el dano aplicado). Todo lo que llega se trata como dato: se descarta lo mal
-- formado, lo muy seguido, lo de jefes ya vencidos por este jugador y lo lejano. Pool y tope de objetos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Protocolo = require("@game/ReplicatedStorage/Compartido/Protocolo")
local Formato = require("@game/ReplicatedStorage/Compartido/Formato")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Malla = require("@game/ReplicatedStorage/Vista/Malla")

local Proyectiles = {}

local MAX_ACTIVOS = 24 -- proyectiles dibujandose a la vez
local MAX_POR_SEG = 40 -- mensajes aceptados por segundo
local MAX_DIST = 300 -- studs de la camara al jefe: mas lejos no se dibuja
local DURACION_ARPON = 0.2 -- s
local MAX_VIAJE = 10 -- s: un torpedo que tarda mas es un mensaje raro
local LARGO = { arpon = 3, torpedo = 1.6 }

local function finito(n)
	return type(n) == "number" and n == n and math.abs(n) < 1e7
end

-- ¿Es un mensaje Fx bien formado? (la forma de "Contratos comunes" del PLAN)
function Proyectiles.valido(m)
	if type(m) ~= "table" or (m.k ~= "arpon" and m.k ~= "torpedo") then
		return false
	end
	local de = m.de
	if type(de) ~= "table" or not finito(de.x) or not finito(de.y) or not finito(de.z) then
		return false
	end
	if not finito(m.zona) or m.zona % 1 ~= 0 or Zonas.LISTA[m.zona] == nil then
		return false
	end
	if not finito(m.danio) or m.danio < 0 or not finito(m.t) then
		return false
	end
	if m.k == "torpedo" and (not finito(m.impacto) or m.impacto < m.t or m.impacto - m.t > MAX_VIAJE) then
		return false
	end
	return true
end

local function primeraParte(obj)
	return if obj:IsA("BasePart") then obj else obj:FindFirstChildWhichIsA("BasePart", true)
end

function Proyectiles.nuevo(ctx)
	local Tema = ctx.tema
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Proyectiles"
	carpeta.Parent = workspace
	local libres = { arpon = {}, torpedo = {}, soga = {} }
	local activos = {}
	local servidor
	local ventana, enVentana = 0, 0

	local function parteFina(nombre, tam, color, material)
		local p = Instance.new("Part")
		p.Name = nombre
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = material
		p.Color = color
		p.Size = tam
		return p
	end

	local respaldo = {
		arpon = function(lado)
			local m = Instance.new("Model")
			parteFina("Asta", Vector3.new(0.18, 0.18, lado), Tema.color.Texto, Enum.Material.SmoothPlastic).Parent = m
			local punta = parteFina("Punta", Vector3.new(0.4, 0.4, 0.7), Tema.color.Luz, Enum.Material.Neon)
			punta.CFrame = CFrame.new(0, 0, -lado / 2)
			punta.Parent = m
			return m
		end,
		torpedo = function(lado)
			local m = Instance.new("Model")
			local cuerpo = parteFina("Cuerpo", Vector3.new(0.7, 0.7, lado), Tema.color.OxigenoBajo, Enum.Material.SmoothPlastic)
			cuerpo.Shape = Enum.PartType.Ball
			cuerpo.Parent = m
			local aleta = parteFina("Aleta", Vector3.new(0.9, 0.1, 0.4), Tema.color.Texto, Enum.Material.SmoothPlastic)
			aleta.CFrame = CFrame.new(0, 0, lado * 0.4)
			aleta.Parent = m
			return m
		end,
	}

	-- Agrega la estela de burbujas a un torpedo recien creado (dos puntos en la cola y un Trail entre ellos).
	local function estela(obj)
		local p = primeraParte(obj)
		if not p then
			return
		end
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.25, LARGO.torpedo * 0.4), Vector3.new(0, -0.25, LARGO.torpedo * 0.4)
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Name = "Estela"
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.5
		t.LightEmission = 0.6
		t.FaceCamera = true
		t.Color = ColorSequence.new(Tema.color.Texto, Tema.color.OxigenoBajo)
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		t.Enabled = not ctx.ui.movimientoReducido()
		t.Parent = p
	end

	local function tomar(tipo)
		local obj = table.remove(libres[tipo])
		if not obj then
			if tipo == "soga" then
				obj = parteFina("Soga", Vector3.new(0.08, 0.08, 1), Tema.color.TextoSuave, Enum.Material.Neon)
			else
				obj = Malla.crear(tipo, { cframe = CFrame.new(), lado = LARGO[tipo], anclada = true, colision = false, respaldo = respaldo[tipo] })
				if obj and tipo == "torpedo" then
					estela(obj)
				end
			end
		end
		if obj then
			obj.Parent = carpeta
		end
		return obj
	end

	local function soltar(p)
		p.obj.Parent = nil
		table.insert(libres[p.k], p.obj)
		if p.soga then
			p.soga.Parent = nil
			table.insert(libres.soga, p.soga)
		end
	end

	local function poner(obj, cf)
		if obj:IsA("BasePart") and obj.Name == "Soga" then
			obj.CFrame = cf
		else
			obj:PivotTo(cf)
		end
	end

	-- Donde le pega al jefe: en el borde del lado de donde viene, no en el centro.
	local function destino(zona, de)
		local pieza = servidor and servidor:FindFirstChild("Jefe" .. zona)
		if not pieza or not pieza:IsA("BasePart") then
			return nil
		end
		local def = Jefes.porId[Zonas.LISTA[zona].jefe]
		local c = pieza.Position
		local dir = de - c
		if dir.Magnitude < 0.5 or not def then
			return c
		end
		return c + dir.Unit * def.tamano * 0.4
	end

	local function llegar(p, pos)
		if ctx.fx then
			ctx.fx.numeroMundo(pos, "-" .. Formato.formatear(p.danio), if p.k == "torpedo" then Tema.color.OxigenoBajo else Tema.color.Texto, p.danio >= 100)
			if p.k == "torpedo" then
				ctx.fx.estallido(pos, Tema.color.OxigenoBajo, 18)
				ctx.fx.estallido(pos, Tema.color.Texto, 8)
			else
				ctx.fx.estallido(pos, Tema.color.Peligro, 8)
			end
		end
		if ctx.sonido then
			ctx.sonido.reproducir(if p.k == "torpedo" then "explosion" else "golpe")
		end
	end

	local function paso()
		local ahora = workspace:GetServerTimeNow()
		local reloj = os.clock()
		for i = #activos, 1, -1 do
			local p = activos[i]
			local fin = destino(p.zona, p.de)
			local k
			if p.k == "torpedo" then
				k = (ahora - p.t0) / math.max(p.t1 - p.t0, 0.05)
			else
				k = (reloj - p.t0) / DURACION_ARPON
			end
			if not fin or k >= 1 then
				if fin then
					llegar(p, fin)
				end
				soltar(p)
				table.remove(activos, i)
			else
				k = math.max(k, 0)
				local pos = p.de:Lerp(fin, k)
				local dir = fin - p.de
				if dir.Magnitude > 0.1 then
					poner(p.obj, CFrame.lookAt(pos, pos + dir))
				end
				if p.k == "arpon" then
					local largo = (pos - p.de).Magnitude
					if largo > 0.2 then
						p.soga.Size = Vector3.new(0.08, 0.08, largo)
						poner(p.soga, CFrame.lookAt(p.de:Lerp(pos, 0.5), pos))
					end
				end
			end
		end
	end

	local function alMensaje(m)
		if not Proyectiles.valido(m) then
			return
		end
		local reloj = os.clock()
		if reloj - ventana >= 1 then
			ventana, enVentana = reloj, 0
		end
		enVentana += 1
		if enVentana > MAX_POR_SEG or #activos >= MAX_ACTIVOS then
			return
		end
		local estado = ctx.espejo.estado()
		local idJefe = Zonas.LISTA[m.zona].jefe
		if not estado or (estado.jefes and estado.jefes[idJefe] == true) then
			return
		end
		local cam = workspace.CurrentCamera
		local de = Vector3.new(m.de.x, m.de.y, m.de.z)
		local fin = destino(m.zona, de)
		if not fin or not cam or (cam.CFrame.Position - fin).Magnitude > MAX_DIST then
			return
		end
		local obj = tomar(m.k)
		local soga = if m.k == "arpon" then tomar("soga") else nil
		if not obj or (m.k == "arpon" and not soga) then
			if obj then
				soltar({ k = m.k, obj = obj })
			end
			return
		end
		poner(obj, CFrame.new(de)) -- ya en su lugar antes del primer cuadro (si no, la estela tira una raya desde donde quedo)
		if m.k == "torpedo" then
			local t = primeraParte(obj):FindFirstChild("Estela")
			if t then
				t:Clear()
			end
			if ctx.sonido then
				ctx.sonido.reproducir("torpedo")
			end
		end
		table.insert(activos, {
			k = m.k, zona = m.zona, de = de, danio = m.danio, obj = obj, soga = soga,
			t0 = if m.k == "torpedo" then m.t else reloj, t1 = m.impacto,
		})
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		servidor = mar and mar:WaitForChild(Mapa.CARPETAS.jefes, 60)
	end)
	task.spawn(function()
		local carpetaRemotos = ReplicatedStorage:WaitForChild(Protocolo.REMOTOS.Carpeta)
		local remoto = carpetaRemotos:WaitForChild(Protocolo.REMOTOS.Fx or "Fx", 30)
		if remoto then
			remoto.OnClientEvent:Connect(function(m)
				if not pcall(alMensaje, m) then
					warn("[GoDeeper] proyectiles-error")
				end
			end)
		end
	end)
	local fallas = 0
	RunService.RenderStepped:Connect(function()
		if #activos > 0 and not pcall(paso) then
			fallas += 1
			if fallas == 1 then
				warn("[GoDeeper] proyectiles-error")
			end
		end
	end)

	return {}
end

return Proyectiles
