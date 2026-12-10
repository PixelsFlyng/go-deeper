--!nonstrict
-- Shop (Robux). Se abre solo desde su boton del HUD. Los precios los pone Roblox; aca solo se muestran.
-- El cliente nunca dice "compre": el servidor acredita y la partida llega por el espejo.
local MarketplaceService = game:GetService("MarketplaceService")

local Ui = require("../Ui")
local Tema = require("../Tema")
local Tienda = require("@game/ReplicatedStorage/Compartido/Tienda")
local Comun = require("./Comun")

local PanelTienda = {}

local precios = {} -- "tipo/clave" -> precio real (number) | false si no se pudo leer

local function pedirPrecio(item)
	local clave = item.tipo .. "/" .. item.clave
	if precios[clave] ~= nil or item.id <= 0 then
		return
	end
	precios[clave] = false
	task.spawn(function()
		local tipo = if item.tipo == "pase" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(item.id, tipo)
		end)
		if ok and type(info) == "table" and type(info.PriceInRobux) == "number" and info.PriceInRobux > 0 then
			precios[clave] = info.PriceInRobux
		end
	end)
end

local function precioDe(item)
	return precios[item.tipo .. "/" .. item.clave] or item.precioSugerido
end

local function reloj(seg)
	seg = math.max(0, math.floor(seg))
	return string.format("%d:%02d", seg // 60, seg % 60)
end

function PanelTienda.montar(c, raiz)
	Comun.titulo(raiz, "Passes")
	local tarjetas = {}
	local tituloProductos = nil

	local function crear(item, orden)
		local t = Comun.tarjeta(raiz)
		t.LayoutOrder = orden
		local o = { instancia = t }
		local cab = Instance.new("Frame")
		cab.BackgroundTransparency = 1
		cab.Size = UDim2.new(1, 0, 0, 26)
		cab.LayoutOrder = 1
		cab.Parent = t
		o.nombre = Ui.texto({ texto = item.nombre, tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = cab, truncar = true })
		o.nombre.Size = UDim2.new(0.66, 0, 1, 0)
		o.precio = Ui.texto({
			texto = "", color = Tema.color.Robux, fuente = Tema.fuente.numero, padre = cab, truncar = true,
			alinear = Enum.TextXAlignment.Right,
		})
		o.precio.AnchorPoint = Vector2.new(1, 0)
		o.precio.Position = UDim2.fromScale(1, 0)
		o.precio.Size = UDim2.new(0.32, 0, 1, 0)
		o.desc = Ui.texto({ texto = "", color = Tema.color.TextoSuave, padre = t })
		o.desc.LayoutOrder = 2
		o.extra = Ui.texto({ texto = "", tam = Tema.tam.chico + 1, color = Tema.color.TextoTenue, padre = t })
		o.extra.LayoutOrder = 3
		o.boton = Ui.boton({
			texto = "", padre = t,
			alPulsar = function()
				local it = o.item
				if not it or it.disponible == false or it.comprado == true then
					return
				end
				if it.id > 0 then
					c.sonido.reproducir("boton")
					if it.tipo == "pase" then
						MarketplaceService:PromptGamePassPurchase(c.jugador, it.id)
					else
						MarketplaceService:PromptProductPurchase(c.jugador, it.id)
					end
				elseif c.red.haySimulador() then
					if not c.red.simularCompra(it.tipo, it.clave) then
						c.avisos.toast("The purchase didn't go through. You haven't been charged.", "error")
					end
				end
			end,
		})
		o.boton.instancia.LayoutOrder = 4
		tarjetas[item.tipo .. "/" .. item.clave] = o
		return o
	end

	local obj = {}
	local pie = nil
	function obj.actualizar()
		local e = c.espejo.estado()
		if not e then
			return
		end
		local info = Tienda.info(e, c.espejo.pases())
		local simula = c.red.haySimulador() == true
		local items = {}
		for _, p in info.pases do
			p.tipo = "pase"
			table.insert(items, p)
		end
		for _, p in info.productos do
			p.tipo = "producto"
			table.insert(items, p)
		end
		for k, item in items do
			if item.tipo == "producto" and not tituloProductos then
				tituloProductos = Comun.titulo(raiz, "Boosts")
				tituloProductos.LayoutOrder = 500
			end
			local clave = item.tipo .. "/" .. item.clave
			local o = tarjetas[clave] or crear(item, (if item.tipo == "pase" then 100 else 600) + k)
			o.item = item
			pedirPrecio(item)
			local hay = item.id > 0 or simula or item.comprado == true
			o.instancia.Visible = hay
			o.nombre.Text = item.nombre
			o.desc.Text = item.texto or ""
			local activo = item.tipo == "producto" and (item.restante or 0) > 0
			o.precio.Text = if item.comprado then "" else "R$ " .. tostring(precioDe(item))
			o.extra.Text = if activo then "Active · " .. reloj(item.restante) .. " left" else ""
			o.extra.Visible = activo
			local boton = o.boton
			if item.comprado then
				boton:fijarTexto("Owned ✓")
				boton:fijarHabilitado(false)
			elseif item.disponible == false then
				boton:fijarTexto("Stored to the max")
				boton:fijarHabilitado(false)
			else
				boton:fijarTexto(if item.id > 0 then "Buy for R$ " .. tostring(precioDe(item)) else "Test purchase (Studio only)")
				boton:fijarHabilitado(item.id > 0 or simula)
			end
		end
		if tituloProductos then
			tituloProductos.Visible = true
		end
		if not pie then
			pie = Comun.nota(raiz, info.pie .. " Nothing here skips a boss.", Tema.color.TextoTenue)
			pie.LayoutOrder = 100000
		end
	end
	return obj
end

return PanelTienda
