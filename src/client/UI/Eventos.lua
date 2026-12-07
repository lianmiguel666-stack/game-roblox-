-- Eventos.lua (cliente) — faixa dos EVENTOS AO VIVO no topo da tela
-- Mostra o evento que está rolando (ex.: "🪙 2x COINS 7:41"), ou quando começa o próximo.
-- Quando um evento começa aparece um título grande. Tocar na faixa explica o evento.
-- A conta do evento fica em Shared/Eventos.lua (o servidor usa a mesma conta para dar o bônus).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Util = require(Shared.Util)
local Eventos = require(Shared.Eventos)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)
local Hud = require(script.Parent.Hud)
local Estado = require(script.Parent.Parent.Estado)

local player = Players.LocalPlayer
local gui = Hud.gui

local faixa = T.novo("TextButton", {
	Name = "FaixaEvento", Size = UDim2.fromOffset(250, 34), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70), BackgroundColor3 = T.cores.fundo, BackgroundTransparency = 0.1,
	Text = "", AutoButtonColor = false, Visible = false, Parent = gui,
})
T.canto(faixa, UDim.new(0.5, 0))
local borda = T.borda(faixa, T.cores.amarelo, 2.5)
local grad = T.gradiente(faixa, T.cores.fundo2, T.cores.fundo, 90)
local texto = T.novo("TextLabel", {
	Size = UDim2.new(1, -18, 0.7, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
	Text = "", Parent = faixa,
})
local escala = Instance.new("UIScale")
escala.Parent = faixa
-- segunda linha pequena: bônus de fim de semana
local fimSemana = T.novo("TextLabel", {
	Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0.5, 0, 1, 3), AnchorPoint = Vector2.new(0.5, 0),
	Text = "🎉 WEEKEND BONUS: +50% coins all day!", TextColor3 = T.cores.amarelo, Visible = false, Parent = faixa,
})

local function posicionar(area)
	area = area or Hud.area
	local s = area.escala or 1
	escala.Scale = s
	faixa.Position = UDim2.fromOffset((area.tela and area.tela.X or workspace.CurrentCamera.ViewportSize.X) / 2, (area.topo or 60) + 20 * s)
end
Hud.aoLayout.Event:Connect(posicionar)
posicionar()

local hudVisivel = true
Hud.aoMostrar.Event:Connect(function(v) hudVisivel = v end)

local eventoAnterior = false -- false = ainda não olhou nenhuma vez
local function anunciar(ev)
	N.titulo(ev.icone .. " " .. ev.nome .. "! " .. ev.icone, ev.desc, ev.cor, 3.5)
	T.som("sucesso", 0.6, 1.2)
	local esc = Instance.new("UIScale")
	esc.Scale = 1.4
	esc.Parent = texto
	T.tween(esc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.6, function() esc:Destroy() end)
end

faixa.MouseButton1Click:Connect(function()
	local ev, fim, prox, proxEv = Eventos.atual(Estado.agora())
	if ev then
		N.mostrar(ev.icone .. " " .. ev.nome .. ": " .. ev.desc .. " (" .. Util.tempo(fim - Estado.agora()) .. " left)", "especial", 5)
	elseif proxEv then
		N.mostrar("Next live event: " .. proxEv.icone .. " " .. proxEv.nome .. " in " .. Util.tempo(prox - Estado.agora()) .. ". " .. proxEv.desc, "info", 5)
	end
end)

local function atualizar()
	local agora = Estado.agora()
	local ev, fim, prox, proxEv = Eventos.atual(agora)
	local fds = Eventos.fimDeSemana(agora)
	if ev then
		texto.Text = ev.icone .. " " .. ev.nome .. "  " .. Util.tempo(fim - agora)
		texto.TextColor3 = ev.cor
		borda.Color = ev.cor
		faixa.BackgroundTransparency = 0.1
		faixa.Size = UDim2.fromOffset(250, 34)
	elseif proxEv then
		texto.Text = "Next: " .. proxEv.icone .. " " .. proxEv.nome .. " in " .. Util.tempo(prox - agora)
		texto.TextColor3 = Color3.fromRGB(215, 205, 235)
		borda.Color = T.cores.fundo3
		faixa.BackgroundTransparency = 0.35
		faixa.Size = UDim2.fromOffset(230, 26)
	end
	fimSemana.Visible = fds
	faixa.Visible = hudVisivel and Estado.perfil ~= nil
	-- começou um evento agora (e não é o primeiro olhar, para não anunciar ao entrar no meio dele)
	local id = ev and ev.id or nil
	if eventoAnterior ~= false and id and id ~= eventoAnterior then anunciar(ev) end
	if eventoAnterior == false and Estado.perfil then
		eventoAnterior = id
		-- entrou no meio de um evento: avisa de leve
		if ev then task.delay(6, function() N.mostrar(ev.icone .. " Live event: " .. ev.nome .. "! " .. ev.desc, "especial", 5) end) end
	elseif eventoAnterior ~= false then
		eventoAnterior = id
	end
end

task.spawn(function()
	while true do
		local ok, err = pcall(atualizar)
		if not ok then warn("[Eventos] " .. tostring(err)) end
		-- brilho pulsando enquanto tem evento
		if Eventos.atual(Estado.agora()) then
			grad.Rotation = (grad.Rotation + 45) % 360
		end
		task.wait(1)
	end
end)

return {}
