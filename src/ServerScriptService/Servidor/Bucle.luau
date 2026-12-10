--!nonstrict
-- El bucle del servidor: un Heartbeat con acumuladores (nada se calcula cada cuadro).
--   cada TICK_SEG (0,2 s): posicion (Vigia), hondura, aire, salir a flote, luces y tesoros; criaturas, jefes y reapariciones
--   cada SINCRO_SEG (0,5 s): un parche por jugador, solo si cambio algo
--   cada 1 s: personaje, leaderstats, tabla de records, autoguardado y pases pendientes
local RunService = game:GetService("RunService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Oxigeno = require("@game/ReplicatedStorage/Compartido/Buceo/Oxigeno")
local Consejo = require("@game/ReplicatedStorage/Compartido/Buceo/Consejo")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Tablero = require("./Tablero")
local Vigia = require("./Mar/Vigia")
local Recolectables = require("./Mar/Recolectables")
local Criaturas = require("./Mar/Criaturas")
local Jefes = require("./Mar/Jefes")
local Buzo = require("./Mar/Buzo")
local Records = require("./Mar/Records")

local Bucle = {}

local MAX_PASO = 1 -- s: tras un tiron largo no se avanza de golpe mas que esto
local HONDO_BAJADA = 5 -- m: una bajada cuenta si paso de aca y volvio a la superficie
local SUPERFICIE = 2 -- m

-- Corre fn(reg) para cada jugador; un error de uno no frena a los demas (un warn por jugador y tipo).
local function cadaUno(lista, codigo, fn)
	for _, reg in lista do
		local ok = pcall(fn, reg)
		if not ok then
			reg.errores = reg.errores or {}
			if not reg.errores[codigo] then
				reg.errores[codigo] = true
				warn("[GoDeeper] " .. codigo .. "-error")
			end
		end
	end
end

local function una(codigo, fn, ...)
	if not pcall(fn, ...) then
		warn("[GoDeeper] " .. codigo .. "-error")
	end
end

local function raizViva(reg)
	local personaje = reg.jugador.Character
	if personaje == nil then
		return nil
	end
	local humanoide = personaje:FindFirstChildOfClass("Humanoid")
	local raiz = personaje:FindFirstChild("HumanoidRootPart")
	if humanoide == nil or humanoide.Health <= 0 or raiz == nil or not raiz:IsA("BasePart") then
		return nil
	end
	return raiz
end

local function aireLleno(reg)
	local eq = reg.partida:equipo()
	reg.vivo.oxigenoMax = eq.oxigenoMax
	reg.vivo.oxigeno = eq.oxigenoMax
end

-- Pierde la mitad de la mochila y el aire vuelve lleno. Si Partida ya emitio `sinAire`, se le suma el consejo.
function Bucle.sinAire(reg, metros)
	local partida = reg.partida
	local antes = #reg.sucesos
	local r = partida:perderMitad()
	-- En el ring de un jefe, lo que falta para ganarle (arpon o aire) dice mas que el tanque (R2).
	local zona = Zonas.LISTA[reg.vivo.anillo or 0]
	local consejo = zona and zona.jefe and Consejo.jefe(partida:estado(), reg.pases, zona.jefe)
	if consejo == nil then
		consejo = Consejo.sinAire(partida:estado(), reg.pases, metros)
	end
	local suceso = nil
	for i = #reg.sucesos, antes + 1, -1 do
		if reg.sucesos[i].tipo == "sinAire" then
			suceso = reg.sucesos[i]
			break
		end
	end
	if suceso == nil then
		suceso = { tipo = "sinAire", perdidos = if type(r) == "table" then r.perdidos else nil }
		table.insert(reg.sucesos, suceso)
	end
	suceso.consejo = consejo
	reg.buceando = false
	aireLleno(reg)
end

-- Lo llama Buzo cuando el personaje muere bajo el agua: reiniciar no es una salida gratis.
function Bucle.alMorir(reg)
	if reg.fase == "listo" and reg.partida then
		Bucle.sinAire(reg, reg.vivo.metros or 0)
	end
end

local function devolver(reg, raiz, ahora)
	local p = reg.vigia.pos
	local personaje = reg.jugador.Character
	raiz.AssemblyLinearVelocity = Vector3.zero
	personaje:PivotTo(CFrame.new(p.x, p.y, p.z) * raiz.CFrame.Rotation)
	Vigia.fijar(reg, p, ahora)
	reg.partida:emitir({ tipo = "corregido" })
end

local function tickJugador(reg, dt, ahora)
	local raiz = raizViva(reg)
	if raiz == nil then
		reg.pos, reg.posPrev = nil, nil
		return
	end
	local partida = reg.partida
	local v3 = raiz.Position
	-- (1) posicion validada. Anclado (Muelle) o recien aparecido, donde esta lo puso el servidor (P2).
	local personaje = reg.jugador.Character
	local delServidor = raiz.Anchored or reg.personajeVisto ~= personaje
	reg.personajeVisto = personaje
	if Vigia.revisar(reg, { x = v3.X, y = v3.Y, z = v3.Z }, ahora, delServidor) then
		devolver(reg, raiz, ahora)
		return
	end
	-- (2) hondura y record
	local metros = Mapa.metrosDeY(reg.pos.y)
	reg.vivo.metros = metros
	partida:anotarProfundidad(math.floor(metros))
	-- (3) aire
	local eq = partida:equipo()
	reg.vivo.oxigenoMax = eq.oxigenoMax
	reg.vivo.oxigeno = Oxigeno.paso(math.min(reg.vivo.oxigeno, eq.oxigenoMax), metros, dt, eq.oxigenoMax)
	if reg.vivo.oxigeno <= 0 then
		Bucle.sinAire(reg, metros)
		Buzo.llevarAlPueblo(reg)
		return
	end
	-- (4) una bajada termina al volver a la superficie
	if metros > HONDO_BAJADA then
		reg.buceando = true
	elseif metros <= SUPERFICIE and reg.buceando then
		reg.buceando = false
		partida:anotar("bajadas", 1)
		partida:emitir({ tipo = "salioAFlote" })
	end
	-- (5) luces y tesoros por el camino de este tick, y lo que juntan los drones
	Recolectables.revisar(reg, reg.posPrev, reg.pos, eq.radioRecoger)
	for i = 1, eq.drones or 0 do
		local pd = Buzo.posDron(reg, i)
		if pd then
			Recolectables.revisarDron(reg, pd, eq.radioDron)
		end
	end
	-- (6) boosts
	partida:avanzar(dt)
end

local function zonaDeJefe(idJefe)
	for i, zona in Zonas.LISTA do
		if zona.jefe == idJefe then
			return i
		end
	end
	return 0
end

local GOLPES = {
	golpear = function(reg, fraccion)
		if type(fraccion) ~= "number" or fraccion ~= fraccion or fraccion <= 0 then
			return
		end
		local danio = math.min(1, fraccion) * reg.vivo.oxigenoMax
		reg.vivo.oxigeno = math.max(0, reg.vivo.oxigeno - danio)
		reg.partida:emitir({ tipo = "golpe", danio = math.floor(danio * 10 + 0.5) / 10 })
	end,
	vencer = function(reg, idJefe, botin)
		local r = reg.partida:vencerJefe(idJefe, botin)
		if type(r) == "table" and r.ok then
			reg.partida:emitir({ tipo = "compuerta", zona = zonaDeJefe(idJefe) })
		end
	end,
}

function Bucle.iniciar(J, Compras)
	local tick, sincro, segundo = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		tick += dt
		sincro += dt
		segundo += dt
		if tick >= Config.TICK_SEG then
			local paso = math.min(tick, MAX_PASO)
			tick = 0
			local ahora = workspace:GetServerTimeNow()
			local listos = J.listos()
			cadaUno(listos, "tick", function(reg)
				tickJugador(reg, paso, ahora)
			end)
			una("criaturas", Criaturas.paso, listos, ahora)
			una("jefes", Jefes.paso, listos, paso, ahora, GOLPES)
			una("recolectables", Recolectables.paso, ahora)
		end
		if sincro >= Config.SINCRO_SEG then
			sincro = 0
			cadaUno(J.listos(), "sincro", J.sincronizar)
		end
		if segundo >= 1 then
			segundo = 0
			local reloj = os.clock()
			local listos = J.listos()
			cadaUno(listos, "reflejar", Buzo.reflejar)
			cadaUno(listos, "segundo", function(reg)
				Tablero.actualizar(reg.jugador, reg.partida:estado())
				J.autoguardar(reg, reloj)
				Compras.reintentarPases(reg, reloj)
			end)
			una("records", Records.actualizar, listos)
		end
	end)
end

return Bucle
