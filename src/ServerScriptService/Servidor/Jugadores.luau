--!nonstrict
-- Los jugadores del servidor: carga, partida en memoria, sincronia, guardado y salida.
-- Registro: { jugador, fase, partida, pases, vivo, pos, posPrev, vigia, ultimo, ultimoVivo, sucesos, pedidos, acciones, ... }.
-- fase: "cargando" | "listo" | "fallida" (no se juega ni se guarda) | "perdida" (otro servidor la tomo) | "saliendo".
local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Estado = require("@game/ReplicatedStorage/Compartido/Estado")
local Guardado = require("@game/ReplicatedStorage/Compartido/Guardado")
local Sincro = require("@game/ReplicatedStorage/Compartido/Sincro")
local Partida = require("@game/ReplicatedStorage/Compartido/Buceo/Partida")
local Limite = require("./Puro/Limite")
local Tablero = require("./Tablero")
local Muelle = require("./Mar/Muelle")
local Vigia = require("./Mar/Vigia")

local Jugadores = {}

local MAX_SUCESOS = 30 -- por mensaje
local MAX_BUFER = 120 -- sucesos guardados entre dos sincronias
local CIERRE_SEG = 25

local registros = {} -- [Player] = registro
local dep = nil -- { datos, memoria, sincro (RemoteEvent), compras, buzo, criaturas, jefes }
local guardadosEnCurso = 0
local azar = Random.new()

function Jugadores.iniciar(d)
	dep = d
end

function Jugadores.registro(jugador)
	return registros[jugador]
end

-- Solo para scripts del servidor (por ejemplo, el arnes de pruebas de Studio).
function Jugadores.partidaDe(jugador)
	local reg = registros[jugador]
	return if reg and reg.fase == "listo" then reg.partida else nil
end

-- Los registros con la partida cargada.
function Jugadores.listos()
	local lista = {}
	for _, reg in registros do
		if reg.fase == "listo" then
			table.insert(lista, reg)
		end
	end
	return lista
end

local function mandar(reg, msg)
	if reg.jugador.Parent ~= nil then
		dep.sincro:FireClient(reg.jugador, msg)
	end
end

function Jugadores.avisar(reg, clave)
	mandar(reg, { t = "aviso", clave = clave })
end

local function redondear(v, paso)
	if type(v) ~= "number" or v ~= v then
		return 0
	end
	return math.floor(v / paso + 0.5) * paso
end

-- Lo que el cliente necesita del momento (no se guarda): aire, hondura, captura y ring.
local function vivoPlano(reg)
	local v = reg.vivo
	local captura = nil
	if type(v.captura) == "table" and type(v.captura.id) == "number" then
		captura = { id = v.captura.id, progreso = math.clamp(redondear(v.captura.progreso, 0.01), 0, 1) }
	end
	return {
		oxigeno = redondear(v.oxigeno, 0.1),
		oxigenoMax = redondear(v.oxigenoMax, 0.1),
		metros = redondear(v.metros, 0.1),
		captura = captura,
		anillo = if type(v.anillo) == "number" then v.anillo else 0,
	}
end

-- Lo que cambio desde lo ultimo mandado: { claves, sucesos, pases?, quitar?, vivo? } o nil si no hay nada.
function Jugadores.parche(reg)
	if reg.fase ~= "listo" then
		return nil
	end
	local claves, quitar = Sincro.diferencias(reg.ultimo, Guardado.serializar(reg.partida:estado()))
	local sucesos = {}
	for _, s in Sincro.recortarSucesos(reg.sucesos, MAX_SUCESOS) do
		local plano = Guardado.aPlano(s)
		if plano ~= nil then
			table.insert(sucesos, plano)
		end
	end
	reg.sucesos = {}
	local pases = nil
	if reg.pasesCambiaron then
		reg.pasesCambiaron = false
		pases = table.clone(reg.pases)
	end
	local vivo = vivoPlano(reg)
	if Sincro.igual(reg.ultimoVivo, vivo) then
		vivo = nil
	else
		reg.ultimoVivo = Sincro.copiar(vivo)
	end
	if claves == nil and quitar == nil and #sucesos == 0 and pases == nil and vivo == nil then
		return nil
	end
	return { claves = claves or {}, sucesos = sucesos, pases = pases, quitar = quitar, vivo = vivo }
end

function Jugadores.sincronizar(reg)
	local p = Jugadores.parche(reg)
	if p then
		mandar(reg, {
			t = "parche", claves = p.claves, sucesos = p.sucesos, pases = p.pases, quitar = p.quitar, vivo = p.vivo,
			ahora = workspace:GetServerTimeNow(),
		})
	end
end

-- opciones.silencioso: sin el suceso `pase` (pases recuperados, no comprados recien).
function Jugadores.fijarPases(reg, pases, opciones)
	reg.pases = pases
	reg.pasesCambiaron = true
	if reg.partida then
		reg.partida:fijarPases(pases, opciones)
	end
end

local function sacar(reg, texto)
	if reg.jugador.Parent ~= nil then
		reg.jugador:Kick(texto)
	end
end

-- Guarda en el acto. final libera la sesion. Devuelve true solo si quedo guardado.
function Jugadores.guardar(reg, final)
	if reg.fase ~= "listo" and not (final and reg.fase == "saliendo") then
		return false
	end
	guardadosEnCurso += 1
	local corrio, ok, motivo = pcall(dep.datos.guardar, dep.datos, reg.jugador.UserId, reg.partida:estado(), { final = final == true })
	guardadosEnCurso -= 1
	if not corrio then
		ok, motivo = false, "error"
	end
	if not ok then
		warn("[GoDeeper] guardado-" .. tostring(motivo))
		if motivo == "perdida" then
			reg.fase = "perdida"
			Jugadores.avisar(reg, "sesion-perdida")
			sacar(reg, "Your game was opened on another server.")
		end
	elseif not final then
		Jugadores.avisar(reg, "guardado")
	end
	return ok == true
end

-- Autoguardado escalonado: cada jugador tiene su propio reloj (arranca con un desfase al azar).
function Jugadores.autoguardar(reg, ahora)
	if reg.fase ~= "listo" or reg.guardando or ahora < reg.proximoGuardado then
		return
	end
	reg.proximoGuardado = ahora + Config.AUTOGUARDADO_SEG
	reg.guardando = true
	task.spawn(function()
		Jugadores.guardar(reg, false)
		reg.guardando = false
	end)
end

-- Llama fn(...) de otro modulo sin que su error corte lo que sigue.
local function seguro(codigo, fn, ...)
	if fn and not pcall(fn, ...) then
		warn("[GoDeeper] " .. codigo .. "-error")
	end
end

local function cargar(reg)
	local jugador = reg.jugador
	local ok, valor = dep.datos:cargar(jugador.UserId)
	if registros[jugador] ~= reg then
		-- Se fue mientras cargaba: soltar la sesion sin tocar la partida.
		if ok then
			dep.datos:liberar(jugador.UserId)
		end
		return
	end
	if not ok then
		reg.fase = "fallida"
		warn("[GoDeeper] carga-" .. tostring(valor))
		Jugadores.avisar(reg, "carga-fallida")
		return
	end
	local estado = valor or Estado.nuevo(os.time(), azar:NextInteger(1, 0x7fffffff))
	local pases, completos = dep.compras.verificarPases(jugador, reg.pases)
	if registros[jugador] ~= reg then
		dep.datos:liberar(jugador.UserId)
		return
	end
	reg.pasesIncompletos = not completos
	reg.pases = pases
	local partida = Partida.nuevo(estado, { pases = pases })
	partida:on("*", function(s)
		table.insert(reg.sucesos, s)
		if #reg.sucesos > MAX_BUFER then
			table.remove(reg.sucesos, 1)
		end
	end)
	reg.partida = partida
	local eq = partida:equipo()
	reg.vivo = { oxigeno = eq.oxigenoMax, oxigenoMax = eq.oxigenoMax, metros = 0, captura = nil, anillo = 0 }
	local plano = Guardado.serializar(partida:estado())
	reg.ultimo = Sincro.copiar(plano)
	local vivo = vivoPlano(reg)
	reg.ultimoVivo = Sincro.copiar(vivo)
	reg.sucesos = {}
	reg.pasesCambiaron = false
	reg.fase = "listo"
	reg.proximoGuardado = os.clock() + Config.AUTOGUARDADO_SEG * (0.5 + azar:NextNumber() * 0.5)
	mandar(reg, { t = "todo", estado = plano, pases = table.clone(pases), vivo = vivo, ahora = workspace:GetServerTimeNow() })
	Tablero.actualizar(jugador, partida:estado())
	seguro("aparecer", dep.buzo and dep.buzo.aparecer, reg)
end

-- Un error en la carga (o al armar la partida) deja la fase en "fallida" y suelta la sesion.
local function cargarSeguro(reg)
	if pcall(cargar, reg) then
		return
	end
	warn("[GoDeeper] carga-error")
	local uid = reg.jugador.UserId
	if dep.datos:cargada(uid) then
		pcall(dep.datos.liberar, dep.datos, uid)
	end
	if registros[reg.jugador] == reg then
		reg.fase = "fallida"
		reg.partida = nil
		Jugadores.avisar(reg, "carga-fallida")
	end
end

function Jugadores.entrar(jugador)
	if registros[jugador] then
		return
	end
	local L, A = Config.LIMITE_PEDIDOS, Config.LIMITE_ACCIONES
	local reg = {
		jugador = jugador,
		fase = "cargando",
		pases = Estado.pasesVacios(),
		vivo = { oxigeno = 0, oxigenoMax = 0, metros = 0, captura = nil, anillo = 0 },
		pos = nil,
		posPrev = nil,
		vigia = nil,
		ultimo = {},
		sucesos = {},
		pedidos = Limite.nuevo(L.tasa, L.rafaga),
		acciones = Limite.nuevo(A.tasa, A.rafaga),
		proximoGuardado = math.huge,
	}
	registros[jugador] = reg
	-- Antes de cargar: el personaje que aparece queda anclado en el muelle hasta que el cliente tiene el mundo (P2).
	Muelle.vigilar(jugador, function(pos)
		Vigia.fijar(reg, pos, workspace:GetServerTimeNow())
	end)
	Tablero.crear(jugador)
	Jugadores.avisar(reg, "cargando")
	if dep.memoria then
		Jugadores.avisar(reg, "studio-sin-guardar")
	end
	cargarSeguro(reg)
end

-- Vuelve a probar la carga, solo si habia fallado.
function Jugadores.reintentarCarga(jugador)
	local reg = registros[jugador]
	if reg == nil or reg.fase ~= "fallida" then
		return { ok = false, motivo = "Not now." }
	end
	reg.fase = "cargando"
	Jugadores.avisar(reg, "cargando")
	task.spawn(cargarSeguro, reg)
	return { ok = true }
end

function Jugadores.salir(jugador)
	local reg = registros[jugador]
	if reg == nil then
		return
	end
	registros[jugador] = nil
	seguro("quitar-muelle", Muelle.quitar, jugador)
	seguro("quitar-criaturas", dep.criaturas and dep.criaturas.quitar, jugador)
	seguro("quitar-jefes", dep.jefes and dep.jefes.quitar, jugador)
	seguro("quitar-buzo", dep.buzo and dep.buzo.quitar, jugador)
	if reg.fase == "listo" then
		reg.fase = "saliendo"
		Jugadores.guardar(reg, true)
	end
end

-- BindToClose: guarda a todos en paralelo y espera hasta ~25 s (incluidos los que ya estaban saliendo).
function Jugadores.cerrar()
	for jugador in registros do
		task.spawn(Jugadores.salir, jugador)
	end
	local inicio = os.clock()
	task.wait()
	while (guardadosEnCurso > 0 or next(registros) ~= nil) and os.clock() - inicio < CIERRE_SEG do
		task.wait(0.25)
	end
end

return Jugadores
