--!nonstrict
-- Market: lo que llevas en la mochila, cuanto vale cada cosa y "Sell all". El servidor calcula la venta;
-- aca se muestra el mismo calculo para que el numero del boton no sorprenda.
local Ui = require("../Ui")
local Tema = require("../Tema")
local Partida = require("@game/ReplicatedStorage/Compartido/Buceo/Partida")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Criaturas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")
local Jefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Comun = require("./Comun")

local PanelMercado = {}

-- Nombre y color de una clave de la mochila ("luz-<zona>", "tesoro-<jefe>" o el id de una criatura).
local function describir(clave)
	local zona = string.match(clave, "^luz%-(.+)$")
	if zona then
		local z = Zonas.porId[zona]
		return (if z then z.nombre else "Deep") .. " Light", Tema.color.Luz
	end
	local jefe = string.match(clave, "^tesoro%-(.+)$")
	if jefe then
		local j = Jefes.porId[jefe]
		return (if j then j.nombre else "Boss") .. " Treasure", Tema.color.Moneda
	end
	local cr = Criaturas.porId[clave]
	if cr then
		local r = Tema.rareza[cr.rareza] or Tema.rareza[1]
		return cr.nombre .. " (" .. r.nombre .. ")", r.color
	end
	return string.sub(clave, 1, 24), Tema.color.TextoSuave
end

function PanelMercado.montar(c, raiz)
	local cuerpo = Instance.new("Frame")
	cuerpo.BackgroundTransparency = 1
	cuerpo.BorderSizePixel = 0
	cuerpo.Size = UDim2.new(1, 0, 0, 0)
	cuerpo.AutomaticSize = Enum.AutomaticSize.Y
	local lista = Instance.new("UIListLayout")
	lista.Padding = UDim.new(0, 4)
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Parent = cuerpo
	Comun.poner(raiz, cuerpo)

	local vacio = Comun.nota(raiz, "Your backpack is empty. Dive and bring something back!")
	local boton = Ui.boton({
		texto = "", padre = raiz,
		alPulsar = function()
			Comun.pedir(c, "vender", nil)
		end,
	})
	Comun.poner(raiz, boton.instancia)

	-- Despues de vender: cuanto dieron los tesoros (el servidor manda `tesoros` en el suceso `vendio`).
	local ventaTesoros = Comun.nota(raiz, "", Tema.color.Moneda)
	ventaTesoros.Visible = false
	c.espejo.alSuceso(function(s)
		if s.tipo == "vendio" then
			local t = s.tesoros
			if type(t) == "number" and t == t and t > 0 and t < 1e15 then
				ventaTesoros.Text = "Treasure: +" .. Comun.fmt(t) .. " coins"
				ventaTesoros.Visible = true
			else
				ventaTesoros.Visible = false
			end
		end
	end)

	local firma = nil
	local obj = {}
	function obj.actualizar()
		local e, eq = c.espejo.estado(), c.espejo.equipo()
		if not e or not eq then
			return
		end
		local filas, total, n = {}, 0, 0
		local nTesoros, valorTesoros = 0, 0
		for clave, cantidad in e.mochila do
			local nombre, color = describir(clave)
			local valor = math.floor(Partida.valor(clave) * eq.venta * cantidad + 0.5)
			total += valor
			n += cantidad
			if string.sub(clave, 1, 7) == "tesoro-" then
				nTesoros += cantidad
				valorTesoros += valor
			else
				table.insert(filas, { nombre = nombre, color = color, cantidad = cantidad, valor = valor })
			end
		end
		-- los tesoros de todos los jefes, juntos y arriba, para que se vea cuanto dan
		if nTesoros > 0 then
			table.insert(filas, { nombre = "Treasures", color = Tema.color.Moneda, cantidad = nTesoros,
				valor = valorTesoros, resumen = true })
		end
		table.sort(filas, function(a, b)
			if a.resumen ~= b.resumen then
				return a.resumen == true
			end
			if a.valor ~= b.valor then
				return a.valor > b.valor
			end
			return a.nombre < b.nombre
		end)
		local nueva = {}
		for _, f in filas do
			table.insert(nueva, f.nombre .. f.cantidad .. f.valor)
		end
		local clave = table.concat(nueva, "|")
		if clave ~= firma then
			firma = clave
			for _, hijo in cuerpo:GetChildren() do
				if hijo:IsA("Frame") then
					hijo:Destroy()
				end
			end
			cuerpo:SetAttribute("n", 0)
			for _, f in filas do
				local fila = Comun.fila(cuerpo,
					if f.resumen then f.nombre .. " ×" .. Comun.fmt(f.cantidad) .. " · " .. Comun.fmt(f.valor)
						else f.nombre .. "  x" .. Comun.fmt(f.cantidad), if f.resumen then "" else Comun.fmt(f.valor))
				fila.izq.TextColor3 = f.color
				fila.der.TextColor3 = Tema.color.Moneda
			end
		end
		vacio.Visible = n == 0
		if n > 0 then
			ventaTesoros.Visible = false -- ya junto algo nuevo
		end
		boton:fijarTexto(if n == 0 then "Nothing to sell" else "Sell all · " .. Comun.fmt(total) .. " coins")
		boton:fijarHabilitado(n > 0)
		boton:fijarResaltado(n > 0)
	end
	return obj
end

return PanelMercado
