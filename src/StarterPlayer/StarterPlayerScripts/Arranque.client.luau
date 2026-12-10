--!nonstrict
-- Arranque del cliente: arma el contexto (ctx) que usan todos los modulos y los pone en marcha en orden.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocolo = require("@game/ReplicatedStorage/Compartido/Protocolo")
local Sincro = require("@game/ReplicatedStorage/Compartido/Sincro")
local Ui = require("./Cliente/Ui")
local Tema = require("./Cliente/Tema")
local Espejo = require("./Cliente/Espejo")
local Red = require("./Cliente/Red")
local Sonido = require("./Cliente/Sonido")
local Musica = require("./Cliente/Musica")
local Avisos = require("./Cliente/Avisos")
local Pantallas = require("./Cliente/Pantallas")
local Fx = require("./Cliente/Fx")
local Ambiente = require("./Cliente/Ambiente")
local CriaturasVista = require("./Cliente/CriaturasVista")
local JefeVista = require("./Cliente/JefeVista")
local JefeBarra = require("./Cliente/JefeBarra")
local Proyectiles = require("./Cliente/Proyectiles")
local TesorosVista = require("./Cliente/TesorosVista")
local Controles = require("./Cliente/Controles")
local Hud = require("./Cliente/Hud")
local Guia = require("./Cliente/Guia")
local Puestos = require("./Cliente/Puestos")
local Sucesos = require("./Cliente/Sucesos")
local Paneles = require("./Cliente/Paneles/Paneles")

local jugador = Players.LocalPlayer
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local remotos = ReplicatedStorage:WaitForChild(Protocolo.REMOTOS.Carpeta)
local sincro = remotos:WaitForChild(Protocolo.REMOTOS.Sincro)

local espejo = Espejo.nuevo()
local registro = {}
local ctx = {
	jugador = jugador,
	ui = Ui,
	tema = Tema,
	espejo = espejo,
	red = Red.nuevo(remotos, espejo),
	registro = {
		poner = function(nombre, gui)
			registro[nombre] = gui
		end,
		obtener = function(nombre)
			return registro[nombre]
		end,
	},
	paneles = nil, -- lo llena Paneles.iniciar
	capas = {
		hud = Ui.pantalla("Hud", 10),
		paneles = Ui.pantalla("Paneles", 20),
		avisos = Ui.pantalla("Avisos", 30),
		pantallas = Ui.pantalla("Pantallas", 40),
	},
}
-- Cada modulo arranca protegido: si uno falla, queda un warn en Salida y el resto (y la escucha de Sincro) sigue.
local function arrancar(nombre, fn, ...)
	local ok, r = pcall(fn, ...)
	if not ok then
		warn("[GoDeeper] arranque " .. nombre .. ": " .. tostring(r))
		return nil
	end
	return r
end

ctx.sonido = arrancar("Sonido", Sonido.nuevo, espejo)
ctx.musica = arrancar("Musica", Musica.nuevo)
ctx.avisos = arrancar("Avisos", Avisos.nuevo, ctx)
arrancar("Pantallas", Pantallas.nuevo, ctx)
ctx.fx = arrancar("Fx", Fx.nuevo, ctx)
arrancar("Ambiente", Ambiente.nuevo, ctx)
arrancar("CriaturasVista", CriaturasVista.nuevo, ctx)
arrancar("JefeVista", JefeVista.nuevo, ctx)
arrancar("JefeBarra", JefeBarra.nuevo, ctx)
arrancar("Proyectiles", Proyectiles.nuevo, ctx)
arrancar("TesorosVista", TesorosVista.nuevo, ctx)
arrancar("Controles", Controles.nuevo, ctx)
arrancar("Hud", Hud.nuevo, ctx)
arrancar("Guia", Guia.nuevo, ctx)
arrancar("Sucesos", Sucesos.nuevo, ctx)
arrancar("Puestos", Puestos.nuevo, ctx)
arrancar("Paneles", Paneles.iniciar, ctx)

-- Ajustes del jugador -> interfaz y musica (el sonido lo mira Sonido en cada efecto).
local ESCALA_TEXTO = { 1, 1.12, 1.25 }
local ultimosAjustes = nil
espejo.alCambiar(function(claves)
	if not claves.ajustes then
		return
	end
	local e = espejo.estado()
	local a = e and e.ajustes
	if not a or Sincro.igual(ultimosAjustes, a) then
		return
	end
	ultimosAjustes = Sincro.copiar(a)
	Ui.fijarEscalaTexto(ESCALA_TEXTO[a.texto] or 1)
	Ui.fijarMovimientoReducido(a.movimiento == true)
	if ctx.musica then
		ctx.musica.aplicarAjustes(a)
	end
end)

-- Recien ahora se escucha al servidor: todos los modulos ya estan suscritos y no se pierde el primer "todo".
sincro.OnClientEvent:Connect(espejo.recibir)
