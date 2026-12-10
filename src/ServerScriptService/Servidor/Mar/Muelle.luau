--!nonstrict
-- Sujeta al buzo en el muelle al aparecer (P2): el HumanoidRootPart queda anclado hasta que el cliente avisa por el
-- remoto `Suelo` que ya tiene el mundo (suelo debajo y agua en el pozo), o hasta TOPE_SEG. En la primera carga el
-- pueblo y el Terrain todavia estan llegando al cliente, que es el que simula al personaje: sin esto, caia por el pozo.
-- Sin requires: `poner` y `sacar` son puras y se prueban fuera de Roblox (servidor_movimiento.test).
local Muelle = {}

Muelle.REMOTO = "Suelo" -- RemoteEvent en ReplicatedStorage.Remotos; el cliente (Suelo.client) usa el mismo nombre
Muelle.TOPE_SEG = 10

local sujetos = {} -- [jugador] = { raiz }
local conexiones = {} -- [jugador] = RBXScriptConnection

-- Puro: anota `s` como lo sujeto de `clave` (reemplaza lo anterior).
function Muelle.poner(tabla, clave, s)
	tabla[clave] = s
	return s
end

-- Puro: si `s` sigue siendo lo sujeto de `clave` (o `s` es nil y hay algo), lo saca y lo devuelve; si no, nil.
-- Asi un aviso repetido o el tope de una aparicion vieja no sueltan la nueva.
function Muelle.sacar(tabla, clave, s)
	local actual = tabla[clave]
	if actual == nil or (s ~= nil and actual ~= s) then
		return nil
	end
	tabla[clave] = nil
	return actual
end

local function soltar(jugador, s)
	local suelto = Muelle.sacar(sujetos, jugador, s)
	if suelto == nil or suelto.raiz.Parent == nil then
		return
	end
	-- Anclado, la posicion es la del servidor (el muelle): queda como la ultima valida antes de soltarlo.
	local p = suelto.raiz.Position
	pcall(suelto.alSoltar, { x = p.X, y = p.Y, z = p.Z })
	suelto.raiz.Anchored = false
	pcall(function()
		suelto.raiz:SetNetworkOwner(jugador)
	end)
end

local function sujetar(jugador, pj, alSoltar)
	local raiz = pj:WaitForChild("HumanoidRootPart", 10)
	if raiz == nil or jugador.Character ~= pj then
		return
	end
	raiz.Anchored = true
	local s = Muelle.poner(sujetos, jugador, { raiz = raiz, alSoltar = alSoltar })
	task.delay(Muelle.TOPE_SEG, soltar, jugador, s)
end

-- Desde que entra: cada aparicion queda sujeta hasta el aviso del cliente o el tope.
-- alSoltar(pos): se llama con la posicion del muelle justo antes de soltar (Vigia.fijar).
function Muelle.vigilar(jugador, alSoltar)
	if conexiones[jugador] then
		return
	end
	conexiones[jugador] = jugador.CharacterAdded:Connect(function(pj)
		sujetar(jugador, pj, alSoltar or function() end)
	end)
end

-- El aviso del cliente: no trae datos y solo suelta a su propio personaje.
function Muelle.avisar(jugador)
	soltar(jugador, nil)
end

function Muelle.quitar(jugador)
	sujetos[jugador] = nil
	if conexiones[jugador] then
		conexiones[jugador]:Disconnect()
		conexiones[jugador] = nil
	end
end

return Muelle
