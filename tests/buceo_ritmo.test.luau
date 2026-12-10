--!nonstrict
-- C43 y C40: la simulacion del ritmo, a resolucion baja, con dos semillas, tiene que cumplir las metas.
local Marco = require("./Marco")
local Simular = require("../sim/Simular")
local Estado = require("../src/ReplicatedStorage/Compartido/Estado")
local Equipo = require("../src/ReplicatedStorage/Compartido/Buceo/Equipo")
local Consejo = require("../src/ReplicatedStorage/Compartido/Buceo/Consejo")
local Ritmo = require("../src/ReplicatedStorage/Compartido/Buceo/Ritmo")
local Oxigeno = require("../src/ReplicatedStorage/Compartido/Buceo/Oxigeno")
local Jefes = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local t = Marco.nuevo("buceo_ritmo")

for _, semilla in { 3, 11 } do
	t:prueba("metas del ritmo, semilla " .. semilla, function()
		local r = Simular.simular({ horas = 8, semilla = semilla, pases = false, dt = 1 })
		for _, c in Simular.evaluar(r) do
			t:verdadero(c.ok, c.nombre .. ": " .. c.valor .. " (" .. c.rango .. ")")
		end
	end)
end

-- C56: con el equipo con que la simulacion pelea al jefe 1, la pelea dura casi un minuto, el aire del
-- tanque alcanza si se esquiva bien y no alcanza si se esquiva mal (y Consejo manda a mejorar).
t:prueba("la pelea del jefe 1: bueno gana, malo pierde, y hay consejo", function()
	local r = Simular.simular({ horas = 1, semilla = 3, pases = false, dt = 1 })
	local f = r.peleas[1]
	t:verdadero(f ~= nil, "no llego al jefe 1 en 1 h")
	t:verdadero(f.duracion >= 45 and f.duracion <= 75, "duracion " .. f.duracion)
	t:verdadero(f.margen >= Ritmo.JEFE.margenAire, "margen bueno " .. f.margen)
	t:verdadero(f.margenMalo < 1, "margen malo " .. f.margenMalo)
	t:verdadero(f.consejoMalo ~= nil, "sin consejo para quien esquiva mal")
end)

t:prueba("el aire de la pelea es solo el del tanque (sin burbujas) y los golpes pesan", function()
	local estado = Estado.nuevo(0, 1)
	estado.mejoras.tanque, estado.mejoras.arpon = 10, 5
	local eq = Equipo.calcular(estado.mejoras, {}, {})
	local bueno = Consejo.estimarPelea(eq, "cangrejo")
	local malo = Consejo.estimarPelea(eq, "cangrejo", Ritmo.JEFE.golpesMalo)
	t:verdadero(malo.porSeg > bueno.porSeg and malo.margen < bueno.margen, "malo no cuesta mas aire")
	t:igual(bueno.duracion, malo.duracion)
	-- peor caso: le pegan todos los ataques; cada uno saca `danio` del aire maximo
	local ciclo, danio = 0, 0
	for _, a in Jefes.porId.cangrejo.ataques do
		ciclo += (a.aviso + a.duracion + a.pausa) / #Jefes.porId.cangrejo.ataques
		danio += a.danio / #Jefes.porId.cangrejo.ataques
	end
	t:verdadero(danio < 0.25, "un golpe saca " .. danio .. " del aire")
	t:verdadero(danio / ciclo * bueno.duracion * eq.oxigenoMax > danio * eq.oxigenoMax, "los golpes pasan de uno")
	for _, j in Jefes.LISTA do
		t:igual(j.burbujas, nil, j.id)
		t:igual(Ritmo.JEFE.golpesMalo / Ritmo.JEFE.golpesRecibidos, 3, "malo = 3 x bueno")
	end
end)

t:prueba("con equipo justo, Consejo no manda a pelear si el aire no da 1,5 peleas", function()
	local estado = Estado.nuevo(0, 1)
	estado.mejoras.arpon = 40 -- pelea cortisima: lo unico que limita es el aire
	for _, id in { "cangrejo", "anguila", "pulpo" } do
		local est = Consejo.estimarPelea(Equipo.calcular(estado.mejoras, {}, {}), id)
		local texto = Consejo.jefe(estado, {}, id)
		t:igual(texto == nil, est.margen >= Ritmo.JEFE.margenAire, id)
	end
end)

t:prueba("los argumentos raros de la simulacion se rechazan", function()
	t:igual(Simular.leerArgs({ "--horas", "0" }), nil)
	t:igual(Simular.leerArgs({ "--semilla", "1.5" }), nil)
	t:igual(Simular.leerArgs({ "--nada", "1" }), nil)
	t:igual(Simular.leerArgs({ "--pases", "algunos" }), nil)
	t:igual(Simular.leerArgs({}).horas, 8)
end)

t:fin()
