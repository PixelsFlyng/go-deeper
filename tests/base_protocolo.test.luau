--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local P = require(C .. "Protocolo")
local Config = require(C .. "Config")
local Estado = require(C .. "Estado")
local t = Marco.nuevo("base_protocolo")

local function ok(accion, ...)
	local bien, args = P.validarPedido(accion, ...)
	t:verdadero(bien, tostring(accion) .. " debia pasar: " .. tostring(args))
	return args
end
local function no(accion, ...)
	local bien = P.validarPedido(accion, ...)
	t:igual(bien, false, tostring(accion) .. " debia rechazarse con " .. tostring((...)))
end

local MALOS_NUM = { -1, 0, 1.5, 0 / 0, math.huge, -math.huge, "1", true, {}, 1e10, string.rep("9", 500) }

t:prueba("las acciones del contrato existen, y solo esas", function()
	local esperadas = { "vender", "comprarMejora", "saltearGuia", "fijarAjuste", "reintentarCarga" }
	local n = 0
	for a in P.ACCIONES do
		n += 1
	end
	t:igual(n, #esperadas)
	for _, a in esperadas do
		t:verdadero(P.ACCIONES[a] ~= nil, a)
	end
	t:igual(P.ACCIONES.reintentarCarga.servidor, true)
	t:igual(P.REMOTOS, { Carpeta = "Remotos", Pedir = "Pedir", Accion = "Accion", Sincro = "Sincro", Fx = "Fx", SimularCompra = "SimularCompra" })
	t:igual(#P.AVISOS, 6)
	t:igual(P.TIPOS_ACCION, { "red", "arpon" })
end)

t:prueba("acciones de la v1 ya no existen", function()
	for _, a in { "comprar", "tocarEvento", "emerger", "descender", "fijarAuto", "usarHabilidad", "cobrarEncargo" } do
		no(a)
		no(a, 1)
	end
end)

t:prueba("acciones sin argumentos: ni uno de mas", function()
	for _, a in { "vender", "saltearGuia", "reintentarCarga" } do
		ok(a)
		t:igual(ok(a).n, 0)
		no(a, 1)
		no(a, nil)
		no(a, "x")
		no(a, {})
	end
end)

t:prueba("comprarMejora: un id valido", function()
	t:igual(ok("comprarMejora", "tanque"), { "tanque", n = 1 })
	ok("comprarMejora", "abc_DEF-123")
	ok("comprarMejora", string.rep("a", 40))
	no("comprarMejora", string.rep("a", 41))
	for _, malo in { "", "con espacio", "a.b", "a/b", "tilde\195\177", 5, true, {}, 0 / 0 } do
		no("comprarMejora", malo)
	end
	no("comprarMejora")
	no("comprarMejora", nil)
	no("comprarMejora", "a", "b")
	no("comprarMejora", "a", nil)
end)

t:prueba("fijarAjuste: id y valor (bool o entero 1..3)", function()
	t:igual(ok("fijarAjuste", "sonido", true), { "sonido", true, n = 2 })
	ok("fijarAjuste", "musica", false)
	ok("fijarAjuste", "texto", 1)
	ok("fijarAjuste", "texto", 3)
	for _, malo in { 0, 4, -1, 1.5, 0 / 0, math.huge, -math.huge, "2", "true", {}, 1e10, 2 ^ 53 } do
		no("fijarAjuste", "texto", malo)
	end
	no("fijarAjuste", "mal id", true)
	no("fijarAjuste", 5, true)
	no("fijarAjuste", "sonido")
	no("fijarAjuste", "sonido", nil)
	no("fijarAjuste", "sonido", true, 1)
	no("fijarAjuste", nil, true)
end)

t:prueba("accion desconocida o rara", function()
	no("noExiste")
	no("")
	no(nil)
	no(5)
	no({})
	no("__index")
	no("n")
	no(string.rep("a", 41))
	no(string.rep("a", 5000))
	local bien, motivo = P.validarPedido("noExiste")
	t:igual(bien, false)
	t:igual(motivo, "bad action")
	local _, motivo2 = P.validarPedido("vender", 1)
	t:igual(motivo2, "bad arguments")
end)

t:prueba("los argumentos devueltos son una copia", function()
	local a = ok("comprarMejora", "tanque")
	t:igual(a[1], "tanque")
	t:igual(a.n, 1)
	t:verdadero(P.validarPedido("comprarMejora", "tanque"))
end)

t:prueba("validarAccion: red con un Id entero 1..1e6", function()
	local bien, tipo, arg = P.validarAccion("red", 7)
	t:verdadero(bien)
	t:igual(tipo, "red")
	t:igual(arg, 7)
	t:verdadero((P.validarAccion("red", 1)))
	t:verdadero((P.validarAccion("red", 1e6)))
	t:igual((P.validarAccion("red", 0)), false)
	t:igual((P.validarAccion("red", 1e6 + 1)), false)
	for _, m in MALOS_NUM do
		if m ~= 1e10 and m ~= 0 then
			t:igual((P.validarAccion("red", m)), false, "red " .. tostring(m))
		end
	end
	t:igual((P.validarAccion("red", 1e10)), false)
	t:igual((P.validarAccion("red")), false)
	t:igual((P.validarAccion("red", nil)), false)
end)

t:prueba("validarAccion: arpon con un indice de zona entero 1..50", function()
	local bien, tipo, arg = P.validarAccion("arpon", 50)
	t:verdadero(bien)
	t:igual(tipo, "arpon")
	t:igual(arg, 50)
	t:verdadero((P.validarAccion("arpon", 1)))
	t:igual((P.validarAccion("arpon", 51)), false)
	t:igual((P.validarAccion("arpon", 0)), false)
	t:igual((P.validarAccion("arpon", -3)), false)
	t:igual((P.validarAccion("arpon", 2.5)), false)
	t:igual((P.validarAccion("arpon", 0 / 0)), false)
	t:igual((P.validarAccion("arpon", "3")), false)
	t:igual((P.validarAccion("arpon", { 3 })), false)
	t:igual((P.validarAccion("arpon", math.huge)), false)
	local mal, motivo = P.validarAccion("arpon", 51)
	t:igual(mal, false)
	t:igual(motivo, "bad arguments")
end)

t:prueba("validarAccion: otro tipo, tipo raro o sin tipo se rechaza", function()
	for _, tipo in { "otro", "", "Red", "ARPON", "__index", 5, true, {}, 0 / 0, string.rep("a", 1000) } do
		t:igual((P.validarAccion(tipo, 1)), false, "tipo " .. tostring(tipo))
	end
	t:igual((P.validarAccion(nil, 1)), false)
	t:igual((P.validarAccion()), false)
end)

-- S12: los torpedos los dispara el servidor; no hay remoto ni accion "torpedo".
t:prueba("validarAccion: torpedo se rechaza", function()
	t:igual(P.REMOTOS.Fx, "Fx")
	for _, arg in { 1, 2, 50, 0, -1, 1.5, "1", {} } do
		t:igual((P.validarAccion("torpedo", arg)), false, "torpedo " .. tostring(arg))
	end
	t:igual((P.validarAccion("Torpedo", 1)), false)
	t:igual((P.validarAccion("Fx", 1)), false)
	t:igual(table.find(P.TIPOS_ACCION, "torpedo"), nil)
end)

t:prueba("validarSimulacion usa las claves de Config", function()
	for clave in Config.PASES do
		t:verdadero((P.validarSimulacion("pase", clave)))
		t:igual((P.validarSimulacion("producto", clave)), false)
	end
	for clave in Config.PRODUCTOS do
		t:verdadero((P.validarSimulacion("producto", clave)))
		t:igual((P.validarSimulacion("pase", clave)), false)
	end
	local bien, tipo, clave = P.validarSimulacion("pase", "mochila2")
	t:verdadero(bien)
	t:igual(tipo, "pase")
	t:igual(clave, "mochila2")
	t:igual((P.validarSimulacion("pase", "nada")), false)
	t:igual((P.validarSimulacion("pase", "x2")), false, "pase de la v1")
	t:igual((P.validarSimulacion("producto", "boost")), false, "producto de la v1")
	t:igual((P.validarSimulacion("otro", "mochila2")), false)
	t:igual((P.validarSimulacion("pase", 5)), false)
	t:igual((P.validarSimulacion("pase")), false)
end)

t:prueba("Config coincide con las constantes del estado", function()
	local claves = {}
	for c in Config.PASES do
		table.insert(claves, c)
	end
	table.sort(claves)
	local esp = table.clone(Estado.CLAVES_PASE)
	table.sort(esp)
	t:igual(claves, esp)
	t:igual(Config.PASES.mochila2.precioSugerido, 199)
	t:igual(Config.PASES.venta2.precioSugerido, 249)
	t:igual(Config.PASES.autoventa.precioSugerido, 299)
	t:igual(Config.PASES.dronExtra.precioSugerido, 199)
	t:igual(Config.PRODUCTOS.boostOxigeno.precioSugerido, 29)
	t:igual(Config.PRODUCTOS.boostSuerte.precioSugerido, 39)
	for _, def in Config.PASES do
		t:verdadero(def.id == 0 and def.precioSugerido > 0)
	end
	for _, def in Config.PRODUCTOS do
		t:verdadero(def.id == 0 and def.precioSugerido > 0)
	end
	local nprod = 0
	for _ in Config.PRODUCTOS do
		nprod += 1
	end
	t:igual(nprod, 2)
end)

t:prueba("Config: el resto de los valores del contrato", function()
	t:igual(Config.DATASTORE, "GoDeeper_v2")
	t:igual(Config.PREFIJO_CLAVE, "p_")
	t:igual(Config.MAX_JUGADORES, 8)
	t:igual(Config.TICK_SEG, 0.2)
	t:igual(Config.SINCRO_SEG, 0.5)
	t:igual(Config.LIMITE_PEDIDOS, { tasa = 8, rafaga = 16 })
	t:igual(Config.LIMITE_ACCIONES, { tasa = 10, rafaga = 20 })
	t:igual(Config.VERSION_JUEGO, "3.0.0")
	t:igual(Config.MUSICA, {})
	for _, s in { "oxigenoBajo", "agarrar", "captura", "vender", "mejora", "jefeAviso", "golpe", "victoria", "error", "boton", "chapuzon" } do
		t:igual(Config.SONIDOS[s], "", s)
	end
	t:igual(Config.LIMITE_MENSAJES_TOQUE, nil)
end)

t:fin()
