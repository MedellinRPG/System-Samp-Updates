local imgui = require 'mimgui'
local vkeys = require 'vkeys'
local memory = require 'memory'
local ffi = require 'ffi'
local ok_sampev, sampev = pcall(require, 'samp.events')

local janela_aberta = imgui.new.bool(false)
local aba_atual = 1

-- Sistema de atualizacao obrigatoria (GitHub)
local VERSAO_LOCAL = "2.8"
local URL_VERSAO = "https://raw.githubusercontent.com/MedellinRPG/System-Samp-Updates/main/version.txt"
local URL_SCRIPT = "https://raw.githubusercontent.com/MedellinRPG/System-Samp-Updates/main/System_Samp.lua"
local ARQUIVO_VERSAO_TEMP = getWorkingDirectory() .. "\\SystemSamp_version.txt"
local atualizacao_ok = false
local verificacao_em_andamento = false
local download_atualizacao_em_andamento = false
local proxima_verificacao = 0
local atualizacao_estado = "A verificar atualizacao..."
local versao_servidor = "Desconhecida"
local dlstatus = require('moonloader').download_status

function verificarAtualizacao()
    if verificacao_em_andamento then return end
    verificacao_em_andamento = true
    atualizacao_ok = false
    atualizacao_estado = "A contactar o GitHub..."
    os.remove(ARQUIVO_VERSAO_TEMP)

    if type(downloadUrlToFile) ~= "function" then
        verificacao_em_andamento = false
        atualizacao_estado = "Erro: funcao de download indisponivel."
        return
    end

    local sucesso, erro = pcall(function()
        downloadUrlToFile(URL_VERSAO, ARQUIVO_VERSAO_TEMP, function(id, status)
            if status == dlstatus.STATUS_ENDDOWNLOADDATA then
                verificacao_em_andamento = false
                local ficheiro = io.open(ARQUIVO_VERSAO_TEMP, "r")
                if not ficheiro then
                    atualizacao_estado = "Erro ao ler version.txt do GitHub."
                    atualizacao_ok = false
                    return
                end
                local versao = (ficheiro:read("*a") or ""):gsub("%s+", "")
                ficheiro:close()
                versao_servidor = versao ~= "" and versao or "Desconhecida"
                if versao == VERSAO_LOCAL then
                    atualizacao_ok = true
                    atualizacao_estado = "System Samp atualizado. Acesso autorizado!"
                    if aba_atual == 12 then aba_atual = 1 end
                else
                    atualizacao_ok = false
                    atualizacao_estado = "Versao desatualizada. Atualizacao obrigatoria!"
                    aba_atual = 12
                end
            elseif status == dlstatus.STATUSEX_ENDDOWNLOAD then
                verificacao_em_andamento = false
                if versao_servidor == "Desconhecida" then
                    atualizacao_ok = false
                    atualizacao_estado = "Falha ao contactar o GitHub. Verifica a Internet e o repositorio."
                    aba_atual = 12
                end
            end
        end)
    end)
    if not sucesso then
        verificacao_em_andamento = false
        atualizacao_ok = false
        atualizacao_estado = "Falha ao iniciar verificacao: " .. tostring(erro)
        aba_atual = 12
    end
end

function baixarAtualizacao()
    if download_atualizacao_em_andamento then return end
    if versao_servidor == "Desconhecida" or versao_servidor == VERSAO_LOCAL then
        atualizacao_estado = "Verifica primeiro se existe uma versao nova."
        return
    end
    download_atualizacao_em_andamento = true
    atualizacao_estado = "A descarregar a nova versao do GitHub..."
    local caminho_script = thisScript().path
    local concluido = false
    local sucesso, erro = pcall(function()
        downloadUrlToFile(URL_SCRIPT, caminho_script, function(id, status, p1, p2)
            if status == dlstatus.STATUS_DOWNLOADINGDATA and p2 and p2 > 0 then
                atualizacao_estado = string.format("A descarregar: %d%%", math.floor((p1 / p2) * 100))
            elseif status == dlstatus.STATUS_ENDDOWNLOADDATA then
                concluido = true
                download_atualizacao_em_andamento = false
                atualizacao_estado = "Atualizacao descarregada. A reiniciar o script..."
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Atualizacao concluida. A reiniciar...", -1)
                lua_thread.create(function()
                    wait(1200)
                    thisScript():reload()
                end)
            elseif status == dlstatus.STATUSEX_ENDDOWNLOAD and not concluido then
                download_atualizacao_em_andamento = false
                atualizacao_estado = "Falha ao descarregar. Mantive a versao atual."
            end
        end)
    end)
    if not sucesso then
        download_atualizacao_em_andamento = false
        atualizacao_estado = "Erro ao iniciar download: " .. tostring(erro)
    end
end

-- Estados dos Mods e Configs
local mostrar_fps = imgui.new.bool(false)
local mostrar_ping = imgui.new.bool(false)
local mostrar_status = imgui.new.bool(false)
local correr_interiores = imgui.new.bool(false) -- Permite sprintar em interiores do SA-MP
local destravar_fps = imgui.new.bool(false)
local widescreen_ativo = imgui.new.bool(false)
local aspect_ratio = imgui.new.float(1.78)
local chatkill_id = imgui.new.bool(false)
local damager_info = imgui.new.bool(false)
local tecla_menu_str = "F12"
local tecla_reconnect_str = "F5"
local pos_x = imgui.new.int(20)
local pos_y = imgui.new.int(300)

-- Dados do Damager Info e ChatKill
local ultimo_dano_texto = ""
local tempo_dano = 0
local vida_anterior = nil
local colete_anterior = nil

-- Sistema Premium / VIP
local CODIGO_VIP_MESTRE = "PORTUGA2026" -- Altera aqui o teu codigo VIP secreto
local vip_desbloqueado = false
local input_codigo_vip = imgui.new.char[64]("")
local erro_vip_msg = false

-- Mods Exclusivos Premium
local surf_fly_ativo = imgui.new.bool(false)
local surf_fly_vel = imgui.new.float(1.5)
local sprint_rapido = imgui.new.bool(false)
local folego_infinito = imgui.new.bool(false)
local surf_anim_ativa = false

-- Estados do Auto-Login
local autologin_ativo = imgui.new.bool(false)
local mostrar_senha = imgui.new.bool(false)
local input_senha = imgui.new.char[64]("")
local ja_logou_sessao = false

-- Bloco de Notas
local texto_notas = imgui.new.char[4096]("")

-- Galeria de Prints (In-Game)
local lista_prints = {}
local indice_print = 1
local textura_print = nil
local zoom_print = false
local pedido_apagar_print = false
local pasta_screens = ""

-- Calculo real de FPS
local fps_atual = 0
local contador_frames = 0
local ultimo_tempo_fps = os.clock()

-- Sistema de Captura de Tecla ao Clicar
local capturando_tecla = nil
local tecla_bind_str = "Z"
local tecla_auto_str = "X"
local tecla_spam_atv_str = "F4"
local tecla_spam_trg_str = "UP"

-- Listas e Inputs
local binds = {}
local novo_comando = imgui.new.char[128]("/kitsocio")

local auto_cmds = {}
local novo_cmd_auto = imgui.new.char[128]("/caixinha")
local novo_tempo_min = imgui.new.int(30)
local novo_tempo_seg = imgui.new.int(0)

local auto_spams = {}

-- Caminhos dos Ficheiros
local dir_config = getWorkingDirectory() .. "\\config\\SystemSamp_Portuga"
local arq_geral = dir_config .. "\\geral.json"
local arq_binds = dir_config .. "\\binds.json"
local arq_auto  = dir_config .. "\\autocmds.json"
local arq_spam  = dir_config .. "\\autospams.json"
local arq_login = dir_config .. "\\autologin.json"
local arq_notas = dir_config .. "\\notas.txt"

local fonte = renderCreateFont("Arial", 10, 5)
local fonte_dano = renderCreateFont("Arial", 11, 5)

local mapa_gta = {
    [vkeys.VK_SPACE]  = 16,
    [vkeys.VK_LSHIFT] = 14,
    [vkeys.VK_F]      = 15,
    [vkeys.VK_RETURN] = 15,
    [vkeys.VK_LBUTTON]= 17,
    [vkeys.VK_H]      = 18,
    [vkeys.VK_Y]      = 11,
    [vkeys.VK_N]      = 10
}

local nomes_armas = {
    [0] = "Punho", [1] = "Soco Ingles", [2] = "Taco de Golfe", [3] = "Cassetete",
    [4] = "Faca", [5] = "Taco de Basebol", [6] = "Pa", [7] = "Taco de Bilhar",
    [8] = "Katana", [9] = "Motosserra", [10] = "Dildo", [11] = "Dildo",
    [12] = "Vibrador", [14] = "Flores", [15] = "Bengala", [16] = "Granada",
    [17] = "Gas Lacrimogeneo", [18] = "Molotov", [22] = "Colt 45", [23] = "Silenced",
    [24] = "Desert Eagle", [25] = "Shotgun", [26] = "Sawn-off", [27] = "Combat Shotgun",
    [28] = "Uzi", [29] = "MP5", [30] = "AK-47", [31] = "M4", [32] = "Tec-9",
    [33] = "Rifle", [34] = "Sniper", [35] = "RPG", [36] = "HS Rocket",
    [37] = "Lanca-Chamas", [38] = "Minigun", [39] = "Satchel", [41] = "Spray",
    [42] = "Extintor", [49] = "Atropelamento", [50] = "Helice", [51] = "Explosao"
}

-- Sistema de ultima posicao (separado por servidor e nickname)
local ULTIMA_DIALOG_ID = 28471
local ultima_posicao_dialog_aberta = false
local ultima_posicao_decidida = false
local ultima_posicao_pendente = nil
local ultima_posicao_proxima_gravacao = 0
local ultima_posicao_ultimo_spawn = false
local ultima_posicao_arquivo = nil

local function chaveUltimaPosicao()
    local servidor = "servidor_desconhecido"
    local nick = "jogador_desconhecido"
    local ok, ip, porta = pcall(sampGetCurrentServerAddress)
    if ok and ip then servidor = tostring(ip) .. "_" .. tostring(porta or "") end
    local okid, id = pcall(sampGetPlayerIdByCharHandle, PLAYER_PED)
    if okid and id then
        local oknick, nome = pcall(sampGetPlayerNickname, id)
        if oknick and nome then nick = tostring(nome) end
    end
    local chave = (servidor .. "_" .. nick):gsub("[^%w_%-]", "_")
    return dir_config .. "\\ultima_posicao_" .. chave .. ".json"
end

local function carregarUltimaPosicao()
    ultima_posicao_arquivo = chaveUltimaPosicao()
    local f = io.open(ultima_posicao_arquivo, "r")
    if not f then return nil end
    local ok, dados = pcall(decodeJson, f:read("*a"))
    f:close()
    if ok and type(dados) == "table" and tonumber(dados.x) and tonumber(dados.y) and tonumber(dados.z) then return dados end
    return nil
end

local function guardarUltimaPosicao()
    if not doesCharExist(PLAYER_PED) or isCharDead(PLAYER_PED) then return end
    local x, y, z = getCharCoordinates(PLAYER_PED)
    if not x or not y or not z then return end
    local dados = { x = x, y = y, z = z, heading = getCharHeading(PLAYER_PED), interior = getCharActiveInterior(PLAYER_PED) }
    ultima_posicao_arquivo = ultima_posicao_arquivo or chaveUltimaPosicao()
    local f = io.open(ultima_posicao_arquivo, "w")
    if f then f:write(encodeJson(dados)); f:close() end
end

local function mostrarPerguntaUltimaPosicao()
    if ultima_posicao_dialog_aberta or ultima_posicao_decidida then return end
    local dados = carregarUltimaPosicao()
    if not dados then ultima_posicao_decidida = true; return end
    ultima_posicao_pendente = dados
    ultima_posicao_dialog_aberta = true
    sampShowDialog(ULTIMA_DIALOG_ID, "System Samp - Ultima Posicao", "Deseja voltar a sua ultima posicao?\n\nSIM - Regressar a posicao guardada.\nNAO - Utilizar o spawn normal do servidor.", "SIM", "NAO", 0)
end

local function restaurarUltimaPosicao()
    local d = ultima_posicao_pendente
    if not d or not doesCharExist(PLAYER_PED) then return end
    -- Reaplica apos o spawn normal para evitar que o SetPlayerPos inicial do servidor a sobrescreva.
    lua_thread.create(function()
        wait(700)
        if doesCharExist(PLAYER_PED) and not isCharDead(PLAYER_PED) then
            setCharCoordinates(PLAYER_PED, tonumber(d.x), tonumber(d.y), tonumber(d.z))
            if tonumber(d.heading) then setCharHeading(PLAYER_PED, tonumber(d.heading)) end
        end
    end)
end



if ok_sampev and sampev then
    function sampev.onPlayerDeathNotification(killerId, killedId, reason)
        if chatkill_id[0] then
            local vitima_nome = sampIsPlayerConnected(killedId) and sampGetPlayerNickname(killedId) or "Desconhecido"
            local arma = nomes_armas[reason] or ("Arma " .. tostring(reason))
            if killerId ~= 65535 and sampIsPlayerConnected(killerId) then
                local assassino_nome = sampGetPlayerNickname(killerId)
                sampAddChatMessage(string.format("{FF1A1A}[Kill] {FFFFFF}%s (ID: %d) matou %s (ID: %d) [%s]", assassino_nome, killerId, vitima_nome, killedId, arma), -1)
            else
                sampAddChatMessage(string.format("{FF1A1A}[Kill] {FFFFFF}%s (ID: %d) morreu [%s]", vitima_nome, killedId, arma), -1)
            end
        end
    end

    function sampev.onSendGiveDamage(playerId, damage, weapon, bodypart)
        if damager_info[0] and sampIsPlayerConnected(playerId) then
            local nome = sampGetPlayerNickname(playerId)
            local arma = nomes_armas[weapon] or "Arma"
            ultimo_dano_texto = string.format("{00FF00}+ %.1f {FFFFFF}em %s (ID: %d) [%s]", damage, nome, playerId, arma)
            tempo_dano = os.clock() + 3.0
        end
    end

    function sampev.onSendTakeDamage(playerId, damage, weapon, bodypart)
        if damager_info[0] then
            local arma = nomes_armas[weapon] or "Arma"
            if playerId ~= 65535 and sampIsPlayerConnected(playerId) then
                local nome = sampGetPlayerNickname(playerId)
                ultimo_dano_texto = string.format("{FF1A1A}- %.1f {FFFFFF}de %s (ID: %d) [%s]", damage, nome, playerId, arma)
            else
                ultimo_dano_texto = string.format("{FF1A1A}- %.1f {FFFFFF}[%s]", damage, arma)
            end
            tempo_dano = os.clock() + 3.0
        end
    end

    function sampev.onSendDialogResponse(dialogId, button, listboxId, input)
        if dialogId == ULTIMA_DIALOG_ID then
            ultima_posicao_dialog_aberta = false
            ultima_posicao_decidida = true
            if button == 1 then
                restaurarUltimaPosicao()
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}A regressar a ultima posicao guardada...", -1)
            else
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Spawn normal do servidor selecionado.", -1)
            end
            ultima_posicao_pendente = nil
            return false
        end
    end
end



imgui.OnInitialize(function()
    local style = imgui.GetStyle()
    local colors = style.Colors
    local clr = imgui.Col

    style.WindowRounding = 10.0
    style.ChildRounding = 8.0
    style.FrameRounding = 12.0
    style.GrabRounding = 12.0
    style.ScrollbarRounding = 12.0
    style.WindowBorderSize = 1.5
    style.FrameBorderSize = 1.0
    style.ItemSpacing = imgui.ImVec2(8, 6)

    colors[clr.Text]             = imgui.ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[clr.TextDisabled]     = imgui.ImVec4(0.50, 0.50, 0.50, 1.00)
    colors[clr.WindowBg]         = imgui.ImVec4(0.06, 0.06, 0.06, 0.96)
    colors[clr.ChildBg]          = imgui.ImVec4(0.09, 0.09, 0.09, 1.00)
    colors[clr.Border]           = imgui.ImVec4(0.85, 0.10, 0.10, 0.80)
    colors[clr.FrameBg]          = imgui.ImVec4(0.14, 0.14, 0.14, 1.00)
    colors[clr.FrameBgHovered]   = imgui.ImVec4(0.25, 0.10, 0.10, 1.00)
    colors[clr.FrameBgActive]    = imgui.ImVec4(0.85, 0.10, 0.10, 1.00)
    colors[clr.TitleBg]          = imgui.ImVec4(0.08, 0.08, 0.08, 1.00)
    colors[clr.TitleBgActive]    = imgui.ImVec4(0.75, 0.08, 0.08, 1.00)
    colors[clr.CheckMark]        = imgui.ImVec4(1.00, 0.15, 0.15, 1.00)
    colors[clr.SliderGrab]       = imgui.ImVec4(0.85, 0.10, 0.10, 1.00)
    colors[clr.SliderGrabActive] = imgui.ImVec4(1.00, 0.20, 0.20, 1.00)
    colors[clr.Button]           = imgui.ImVec4(0.80, 0.08, 0.08, 1.00)
    colors[clr.ButtonHovered]    = imgui.ImVec4(0.95, 0.15, 0.15, 1.00)
    colors[clr.ButtonActive]     = imgui.ImVec4(0.60, 0.05, 0.05, 1.00)
    colors[clr.Separator]        = imgui.ImVec4(0.80, 0.10, 0.10, 0.50)
end)

function garantirPasta()
    if not doesDirectoryExist(dir_config) then
        createDirectory(dir_config)
    end
end

function salvarTudo(avisar)
    garantirPasta()
    local dados_gerais = {
        mostrar_fps = mostrar_fps[0],
        mostrar_ping = mostrar_ping[0],
        mostrar_status = mostrar_status[0],
        correr_interiores = correr_interiores[0],
        destravar_fps = destravar_fps[0],
        widescreen_ativo = widescreen_ativo[0],
        aspect_ratio = aspect_ratio[0],
        chatkill_id = chatkill_id[0],
        damager_info = damager_info[0],
        tecla_menu_str = tecla_menu_str,
        tecla_reconnect_str = tecla_reconnect_str,
        pos_x = pos_x[0],
        pos_y = pos_y[0],
        vip_desbloqueado = vip_desbloqueado,
        surf_fly_vel = surf_fly_vel[0]
    }
    local f1 = io.open(arq_geral, "w")
    if f1 then f1:write(encodeJson(dados_gerais)) f1:close() end

    local f2 = io.open(arq_binds, "w")
    if f2 then f2:write(encodeJson(binds)) f2:close() end

    local ac_save = {}
    for _, ac in ipairs(auto_cmds) do
        table.insert(ac_save, { tecla = ac.tecla, comando = ac.comando, minutos = ac.minutos, segundos = ac.segundos })
    end
    local f3 = io.open(arq_auto, "w")
    if f3 then f3:write(encodeJson(ac_save)) f3:close() end

    local sp_save = {}
    for _, sp in ipairs(auto_spams) do
        table.insert(sp_save, { tecla_ativar = sp.tecla_ativar, tecla_spamar = sp.tecla_spamar })
    end
    local f4 = io.open(arq_spam, "w")
    if f4 then f4:write(encodeJson(sp_save)) f4:close() end

    local dados_login = {
        ativo = autologin_ativo[0],
        senha = ffi.string(input_senha)
    }
    local f5 = io.open(arq_login, "w")
    if f5 then f5:write(encodeJson(dados_login)) f5:close() end

    local f6 = io.open(arq_notas, "w")
    if f6 then f6:write(ffi.string(texto_notas)) f6:close() end

    if avisar then
        sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Todas as configuracoes e notas foram salvas!", -1)
    end
end

function aplicarWideScreen(ativo, valor)
    if ativo then
        memory.setuint8(0x6FF420, 0xC3, true)
        memory.setfloat(0xC3EFA4, valor, true)
    else
        memory.setuint8(0x6FF420, 0xA1, true)
        memory.setfloat(0xC3EFA4, 1.3333334, true)
    end
end

function detectarPastaScreens()
    local user = os.getenv("USERPROFILE") or ""
    local caminho1 = user .. "\\Documents\\GTA San Andreas User Files\\SAMP\\screens"
    local caminho2 = user .. "\\OneDrive\\Documents\\GTA San Andreas User Files\\SAMP\\screens"
    if doesDirectoryExist(caminho1) then
        pasta_screens = caminho1
    elseif doesDirectoryExist(caminho2) then
        pasta_screens = caminho2
    else
        pasta_screens = caminho1
    end
end

function carregarPrintAtual()
    if textura_print ~= nil then
        pcall(imgui.ReleaseTexture, textura_print)
        textura_print = nil
    end
    if #lista_prints > 0 and lista_prints[indice_print] then
        local caminho_completo = pasta_screens .. "\\" .. lista_prints[indice_print]
        if doesFileExist(caminho_completo) then
            local ok, tex = pcall(imgui.CreateTextureFromFile, caminho_completo)
            if ok and tex then
                textura_print = tex
            end
        end
    end
end

function atualizarListaPrints()
    detectarPastaScreens()
    lista_prints = {}
    local handle, nome = findFirstFile(pasta_screens .. "\\*.png")
    if handle then
        while nome ~= nil do
            table.insert(lista_prints, nome)
            nome = findNextFile(handle)
        end
        findClose(handle)
    end
    table.sort(lista_prints, function(a, b) return a > b end)
    indice_print = 1
    carregarPrintAtual()
end

function apagarPrintAtual()
    if #lista_prints > 0 and lista_prints[indice_print] then
        local nome_arq = lista_prints[indice_print]
        local caminho_completo = pasta_screens .. "\\" .. nome_arq
        if textura_print ~= nil then
            pcall(imgui.ReleaseTexture, textura_print)
            textura_print = nil
        end
        local removido = os.remove(caminho_completo)
        if removido then
            table.remove(lista_prints, indice_print)
            if indice_print > #lista_prints then
                indice_print = math.max(1, #lista_prints)
            end
            if #lista_prints == 0 then
                zoom_print = false
            else
                carregarPrintAtual()
            end
            sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Print apagada: {FF1A1A}" .. nome_arq, -1)
        else
            sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Nao foi possivel apagar a print!", -1)
            carregarPrintAtual()
        end
    end
end

function carregarTudo()
    if doesFileExist(arq_geral) then
        local f = io.open(arq_geral, "r")
        if f then
            local d = decodeJson(f:read("*a"))
            f:close()
            if type(d) == "table" then
                mostrar_fps[0] = d.mostrar_fps or false
                mostrar_ping[0] = d.mostrar_ping or false
                mostrar_status[0] = d.mostrar_status or false
                correr_interiores[0] = d.correr_interiores or false
                destravar_fps[0] = d.destravar_fps or false
                widescreen_ativo[0] = d.widescreen_ativo or false
                aspect_ratio[0] = d.aspect_ratio or 1.78
                chatkill_id[0] = d.chatkill_id or false
                damager_info[0] = d.damager_info or false
                tecla_menu_str = d.tecla_menu_str or "F12"
                tecla_reconnect_str = d.tecla_reconnect_str or "F5"
                pos_x[0] = d.pos_x or 20
                pos_y[0] = d.pos_y or 300
                vip_desbloqueado = d.vip_desbloqueado or false
                surf_fly_vel[0] = d.surf_fly_vel or 1.5
                if destravar_fps[0] then memory.setuint8(0xBA6794, 0, true) end
                if widescreen_ativo[0] then aplicarWideScreen(true, aspect_ratio[0]) end
            end
        end
    end

    if doesFileExist(arq_binds) then
        local f = io.open(arq_binds, "r")
        if f then
            local d = decodeJson(f:read("*a"))
            f:close()
            if type(d) == "table" then binds = d end
        end
    end

    if doesFileExist(arq_auto) then
        local f = io.open(arq_auto, "r")
        if f then
            local d = decodeJson(f:read("*a"))
            f:close()
            if type(d) == "table" then
                for _, item in ipairs(d) do
                    table.insert(auto_cmds, { tecla = item.tecla or "", comando = item.comando, minutos = item.minutos or 0, segundos = item.segundos or 5, ativo = false, proximo_envio = 0 })
                end
            end
        end
    end

    if doesFileExist(arq_spam) then
        local f = io.open(arq_spam, "r")
        if f then
            local d = decodeJson(f:read("*a"))
            f:close()
            if type(d) == "table" then
                for _, item in ipairs(d) do
                    table.insert(auto_spams, { tecla_ativar = item.tecla_ativar or "F4", tecla_spamar = item.tecla_spamar or "UP", ativo = false })
                end
            end
        end
    end

    if doesFileExist(arq_login) then
        local f = io.open(arq_login, "r")
        if f then
            local d = decodeJson(f:read("*a"))
            f:close()
            if type(d) == "table" then
                autologin_ativo[0] = d.ativo or false
                if d.senha then imgui.StrCopy(input_senha, d.senha) end
            end
        end
    end

    if doesFileExist(arq_notas) then
        local f = io.open(arq_notas, "r")
        if f then
            local conteudo = f:read("*a")
            f:close()
            if conteudo then imgui.StrCopy(texto_notas, conteudo) end
        end
    end
end

function botaoSeletorTecla(id_alvo, texto_atual, largura)
    local em_captura = (capturando_tecla == id_alvo)
    local label = em_captura and "Aperte..." or ("[" .. texto_atual .. "]")
    if em_captura then
        imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.95, 0.50, 0.05, 1.00))
    end
    if imgui.Button(label .. "##" .. id_alvo, imgui.ImVec2(largura, 25)) then
        capturando_tecla = em_captura and nil or id_alvo
    end
    if em_captura then
        imgui.PopStyleColor()
    end
end

function alternarMenu()
    janela_aberta[0] = not janela_aberta[0]
    if not janela_aberta[0] then
        capturando_tecla = nil
        zoom_print = false
    end
end

function botaoAba(texto, id_aba, eh_vip)
    if not atualizacao_ok and id_aba ~= 12 then
        imgui.TextDisabled(texto)
        return
    end
    local ativo = (aba_atual == id_aba)
    if eh_vip then
        if ativo then
            imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.85, 0.65, 0.05, 1.00))
        else
            imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.35, 0.25, 0.05, 1.00))
        end
    elseif not ativo then
        imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.14, 0.14, 0.14, 1.00))
    end

    if imgui.Button(texto, imgui.ImVec2(120, 23)) then
        aba_atual = id_aba
        capturando_tecla = nil
        if id_aba == 8 and #lista_prints == 0 then
            atualizarListaPrints()
        end
    end

    if eh_vip or not ativo then
        imgui.PopStyleColor()
    end
end

function desativarSurfFly()
    surf_fly_ativo[0] = false
    surf_anim_ativa = false
    if doesCharExist(PLAYER_PED) then
        setCharCollision(PLAYER_PED, true)
        freezeCharPosition(PLAYER_PED, false)
        clearCharTasksImmediately(PLAYER_PED)
    end
end

imgui.OnFrame(function() return janela_aberta[0] end, function(player)
    if zoom_print and textura_print ~= nil then
        local sw, sh = getScreenResolution()
        imgui.SetNextWindowPos(imgui.ImVec2(sw * 0.05, sh * 0.05), imgui.Cond.Always)
        imgui.SetNextWindowSize(imgui.ImVec2(sw * 0.90, sh * 0.90), imgui.Cond.Always)
        imgui.Begin("Visualizador In-Game (Clica na imagem para fechar)", nil, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize)
            imgui.Image(textura_print, imgui.ImVec2(sw * 0.88, sh * 0.80))
            if imgui.IsItemClicked() then
                zoom_print = false
            end
            if imgui.Button("Fechar Zoom", imgui.ImVec2(130, 26)) then
                zoom_print = false
            end
            imgui.SameLine()
            if imgui.Button("Apagar Esta Print", imgui.ImVec2(150, 26)) then
                pedido_apagar_print = true
            end
        imgui.End()
    end

    imgui.SetNextWindowSize(imgui.ImVec2(610, 505), imgui.Cond.FirstUseEver)
    imgui.Begin("System Samp By Portuga  //  v2.8", janela_aberta, imgui.WindowFlags.NoCollapse)

    imgui.BeginChild("Sidebar", imgui.ImVec2(136, 0), true)
        imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "  NAVEGACAO")
        imgui.Separator()
        botaoAba("Inicio", 1, false)
        botaoAba("Mods", 2, false)
        botaoAba("Binds", 3, false)
        botaoAba("Auto-Cmds", 4, false)
        botaoAba("Auto-Spam", 5, false)
        botaoAba("Auto-Login", 6, false)
        botaoAba("Bloco Notas", 7, false)
        botaoAba("Galeria", 8, false)
        botaoAba("Configuracoes", 9, false)
        botaoAba("Creditos", 10, false)
        botaoAba("Atualizacao", 12, false)
        imgui.Separator()
        botaoAba(vip_desbloqueado and "Premium [VIP]" or "Premium [LOCK]", 11, true)

        imgui.SetCursorPosY(428)
        imgui.Separator()
        if imgui.Button("Fechar [" .. tecla_menu_str .. "]", imgui.ImVec2(120, 26)) then
            janela_aberta[0] = false
        end
    imgui.EndChild()

    imgui.SameLine()

    imgui.BeginChild("Conteudo", imgui.ImVec2(0, 0), true)
        if aba_atual == 1 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "SYSTEM SAMP")
            imgui.SameLine()
            imgui.TextDisabled("By Portuga")
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "Versao: 2.8")
            imgui.SameLine()
            imgui.TextDisabled(" | Atualizado em: 13/12/2026")
            imgui.Separator()
            local result, meu_id = sampGetPlayerIdByCharHandle(PLAYER_PED)
            local nick = result and sampGetPlayerNickname(meu_id) or "Desconhecido"
            local ping = result and sampGetPlayerPing(meu_id) or 0
            imgui.Text("Jogador: " .. nick .. " (ID: " .. (meu_id or 0) .. ")")
            imgui.Text(string.format("FPS Atual: %d FPS", fps_atual))
            imgui.Text(string.format("Ping Atual: %d ms", ping))
            imgui.Separator()
            imgui.TextColored(imgui.ImVec4(0.8, 0.8, 0.8, 1.0), "Atalhos:")
            imgui.BulletText("Abre/Fecha: [" .. tecla_menu_str .. "] ou /menu")
            imgui.BulletText("Reconectar: [" .. tecla_reconnect_str .. "]")
            imgui.BulletText("Fechar rapido: ESC")
            imgui.BulletText("Recarregar mods: CTRL + R")

        elseif aba_atual == 2 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "MODS E UTILITARIOS")
            imgui.Separator()
            imgui.Checkbox("Mostrar FPS na tela", mostrar_fps)
            imgui.Checkbox("Mostrar Ping na tela", mostrar_ping)
            imgui.Checkbox("Mostrar Vida/Colete numerico", mostrar_status)
            if imgui.Checkbox("Correr em interiores", correr_interiores) then
                salvarTudo(false)
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Correr em interiores " .. (correr_interiores[0] and "ativado!" or "desativado!"), -1)
            end
            if imgui.Checkbox("ID de Players no ChatKill", chatkill_id) then
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}ID no ChatKill " .. (chatkill_id[0] and "ativado!" or "desativado!"), -1)
                salvarTudo(false)
            end
            if imgui.Checkbox("Damager Info (Dano na tela)", damager_info) then
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Damager Info " .. (damager_info[0] and "ativado!" or "desativado!"), -1)
                salvarTudo(false)
            end
            imgui.Separator()
            if imgui.Checkbox("Destravar limite de FPS", destravar_fps) then
                if destravar_fps[0] then
                    memory.setuint8(0xBA6794, 0, true)
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Limite de FPS desativado!", -1)
                else
                    memory.setuint8(0xBA6794, 1, true)
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Limite de FPS ativado!", -1)
                end
            end
            imgui.Separator()
            if imgui.Checkbox("Ativar Wide Screen Custom", widescreen_ativo) then
                aplicarWideScreen(widescreen_ativo[0], aspect_ratio[0])
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Wide Screen " .. (widescreen_ativo[0] and "ativado!" or "desativado!"), -1)
                salvarTudo(false)
            end
            if widescreen_ativo[0] then
                imgui.PushItemWidth(200)
                if imgui.SliderFloat("Esticar / Alargar", aspect_ratio, 0.8, 2.5, "%.2f") then
                    memory.setfloat(0xC3EFA4, aspect_ratio[0], true)
                end
                imgui.PopItemWidth()
            end
            imgui.Separator()
            imgui.Text("Tecla para Reconectar:")
            imgui.SameLine()
            botaoSeletorTecla("reconnect", tecla_reconnect_str, 85)
            imgui.SameLine()
            if imgui.Button("Salvar Tecla", imgui.ImVec2(105, 25)) then
                salvarTudo(true)
            end

        elseif aba_atual == 12 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "ATUALIZACAO OBRIGATORIA")
            imgui.Separator()
            imgui.Text("Versao instalada: " .. VERSAO_LOCAL)
            imgui.Text("Versao no GitHub: " .. versao_servidor)
            imgui.Spacing()
            if atualizacao_ok then
                imgui.TextColored(imgui.ImVec4(0.2, 0.9, 0.3, 1.0), atualizacao_estado)
            else
                imgui.TextColored(imgui.ImVec4(1.0, 0.25, 0.25, 1.0), atualizacao_estado)
                imgui.TextWrapped("Os restantes separadores e funcionalidades ficam bloqueados ate esta versao ser confirmada.")
            end
            imgui.Spacing()
            if imgui.Button("Verificar novamente", imgui.ImVec2(190, 30)) then
                verificarAtualizacao()
            end
            imgui.SameLine()
            if imgui.Button("Descarregar e instalar", imgui.ImVec2(190, 30)) then
                baixarAtualizacao()
            end
            imgui.Spacing()
            imgui.TextWrapped("Repositorio oficial: github.com/MedellinRPG/System-Samp-Updates")
            imgui.TextWrapped("A atualizacao instala o System_Samp.lua do repositorio e reinicia o script automaticamente.")
        elseif aba_atual == 3 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "SISTEMA DE BINDS RAPIDAS")
            imgui.Separator()
            imgui.Text("Tecla:")
            imgui.SameLine()
            botaoSeletorTecla("bind", tecla_bind_str, 85)
            imgui.SameLine()
            imgui.PushItemWidth(160)
            imgui.InputText("Cmd##b", novo_comando, 128)
            imgui.PopItemWidth()
            if imgui.Button("Adicionar Bind", imgui.ImVec2(140, 26)) then
                local c = ffi.string(novo_comando)
                if tecla_bind_str ~= "" and c ~= "" then
                    table.insert(binds, { tecla = tecla_bind_str, comando = c, ativo = true })
                    salvarTudo(false)
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Bind salva: [" .. tecla_bind_str .. "] -> " .. c, -1)
                end
            end
            imgui.Separator()
            for i, b in ipairs(binds) do
                local chk = imgui.new.bool(b.ativo)
                if imgui.Checkbox("##ativo" .. i, chk) then
                    b.ativo = chk[0]
                    salvarTudo(false)
                end
                imgui.SameLine()
                imgui.Text("[" .. b.tecla .. "] " .. b.comando)
                imgui.SameLine()
                if imgui.Button("X##delb" .. i, imgui.ImVec2(24, 22)) then
                    table.remove(binds, i)
                    salvarTudo(false)
                    break
                end
            end

        elseif aba_atual == 4 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "COMANDOS AUTOMATICOS (TEMPO)")
            imgui.Separator()
            imgui.Text("Tecla:")
            imgui.SameLine()
            botaoSeletorTecla("autocmd", tecla_auto_str, 80)
            imgui.SameLine()
            imgui.PushItemWidth(130)
            imgui.InputText("Cmd##ac", novo_cmd_auto, 128)
            imgui.PopItemWidth()

            imgui.PushItemWidth(75)
            imgui.InputInt("Min", novo_tempo_min, 1, 5)
            if novo_tempo_min[0] < 0 then novo_tempo_min[0] = 0 end
            imgui.PopItemWidth()
            imgui.SameLine()
            imgui.PushItemWidth(75)
            imgui.InputInt("Seg", novo_tempo_seg, 1, 5)
            if novo_tempo_seg[0] < 0 then novo_tempo_seg[0] = 0 end
            if novo_tempo_seg[0] > 59 then novo_tempo_seg[0] = 59 end
            imgui.PopItemWidth()

            if imgui.Button("Adicionar Auto-Comando", imgui.ImVec2(190, 26)) then
                local c = ffi.string(novo_cmd_auto)
                local m = novo_tempo_min[0]
                local s = novo_tempo_seg[0]
                if c ~= "" and ((m * 60) + s) >= 1 then
                    table.insert(auto_cmds, { tecla = tecla_auto_str, comando = c, minutos = m, segundos = s, ativo = false, proximo_envio = 0 })
                    salvarTudo(false)
                end
            end
            imgui.Separator()
            for i, ac in ipairs(auto_cmds) do
                local total_seg = (ac.minutos * 60) + ac.segundos
                local chk = imgui.new.bool(ac.ativo)
                if imgui.Checkbox("##auto" .. i, chk) then
                    ac.ativo = chk[0]
                    if ac.ativo then
                        sampSendChat(ac.comando)
                        ac.proximo_envio = os.clock() + total_seg
                    end
                end
                imgui.SameLine()
                local txt_tecla = (ac.tecla ~= "") and ("[" .. ac.tecla .. "] ") or ""
                if ac.ativo then
                    local restante = math.max(0, math.ceil(ac.proximo_envio - os.clock()))
                    imgui.Text(string.format("%s%s (%02dm%02ds) - %02d:%02d", txt_tecla, ac.comando, ac.minutos, ac.segundos, math.floor(restante / 60), restante % 60))
                else
                    imgui.Text(string.format("%s%s (%02dm%02ds) [OFF]", txt_tecla, ac.comando, ac.minutos, ac.segundos))
                end
                imgui.SameLine()
                if imgui.Button("X##delac" .. i, imgui.ImVec2(24, 22)) then
                    table.remove(auto_cmds, i)
                    salvarTudo(false)
                    break
                end
            end

        elseif aba_atual == 5 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "AUTO-SPAM DE TECLAS")
            imgui.Separator()
            imgui.Text("Tecla Ativar:")
            imgui.SameLine()
            botaoSeletorTecla("spam_atv", tecla_spam_atv_str, 85)
            
            imgui.Text("Tecla Spamar:")
            imgui.SameLine()
            botaoSeletorTecla("spam_trg", tecla_spam_trg_str, 85)

            imgui.Spacing()
            if imgui.Button("Adicionar Auto-Spam", imgui.ImVec2(170, 26)) then
                table.insert(auto_spams, { tecla_ativar = tecla_spam_atv_str, tecla_spamar = tecla_spam_trg_str, ativo = false })
                salvarTudo(false)
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Auto-Spam adicionado: [" .. tecla_spam_atv_str .. "] -> [" .. tecla_spam_trg_str .. "]", -1)
            end
            imgui.Separator()
            for i, sp in ipairs(auto_spams) do
                local chk = imgui.new.bool(sp.ativo)
                if imgui.Checkbox("##spam" .. i, chk) then
                    sp.ativo = chk[0]
                end
                imgui.SameLine()
                imgui.Text(string.format("[%s] -> Spamar [%s] %s", sp.tecla_ativar, sp.tecla_spamar, sp.ativo and "[ATIVO]" or "[OFF]"))
                imgui.SameLine()
                if imgui.Button("X##delsp" .. i, imgui.ImVec2(24, 22)) then
                    table.remove(auto_spams, i)
                    salvarTudo(false)
                    break
                end
            end

        elseif aba_atual == 6 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "SISTEMA DE AUTO-LOGIN")
            imgui.Separator()
            if imgui.Checkbox("Ativar Auto-Login ao entrar no servidor", autologin_ativo) then
                ja_logou_sessao = false
                salvarTudo(false)
            end
            imgui.Spacing()
            imgui.Text("Palavra-passe:")
            imgui.PushItemWidth(220)
            local flags_pass = mostrar_senha[0] and 0 or imgui.InputTextFlags.Password
            imgui.InputText("##senha_login", input_senha, 64, flags_pass)
            imgui.PopItemWidth()
            imgui.Checkbox("Mostrar palavra-passe", mostrar_senha)
            imgui.Spacing()
            if imgui.Button("Salvar Auto-Login", imgui.ImVec2(160, 28)) then
                ja_logou_sessao = false
                salvarTudo(true)
            end
            imgui.SameLine()
            if imgui.Button("Forcar Tentativa Agora", imgui.ImVec2(170, 28)) then
                ja_logou_sessao = false
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Auto-Login pronto para o proximo dialogo!", -1)
            end

        elseif aba_atual == 7 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "BLOCO DE NOTAS IN-GAME")
            imgui.Separator()
            imgui.InputTextMultiline("##notas_area", texto_notas, 4096, imgui.ImVec2(-1, 300))
            imgui.Spacing()
            if imgui.Button("Guardar Notas", imgui.ImVec2(150, 28)) then
                salvarTudo(true)
            end
            imgui.SameLine()
            if imgui.Button("Limpar Tudo", imgui.ImVec2(130, 28)) then
                imgui.StrCopy(texto_notas, "")
                salvarTudo(false)
            end

        elseif aba_atual == 8 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "GALERIA DE PRINTS (IN-GAME)")
            imgui.Separator()

            if imgui.Button("Atualizar", imgui.ImVec2(85, 25)) then
                atualizarListaPrints()
            end
            imgui.SameLine()
            if imgui.Button("< Anterior", imgui.ImVec2(85, 25)) and #lista_prints > 0 then
                indice_print = (indice_print > 1) and (indice_print - 1) or #lista_prints
                carregarPrintAtual()
            end
            imgui.SameLine()
            if imgui.Button("Proxima >", imgui.ImVec2(85, 25)) and #lista_prints > 0 then
                indice_print = (indice_print < #lista_prints) and (indice_print + 1) or 1
                carregarPrintAtual()
            end
            imgui.SameLine()
            if imgui.Button("Apagar Print", imgui.ImVec2(105, 25)) and #lista_prints > 0 then
                pedido_apagar_print = true
            end

            if #lista_prints > 0 then
                imgui.Text(string.format("Foto %d/%d: %s", indice_print, #lista_prints, lista_prints[indice_print]))
                if textura_print ~= nil then
                    imgui.Image(textura_print, imgui.ImVec2(420, 235))
                    if imgui.IsItemClicked() then
                        zoom_print = true
                    end
                    imgui.TextDisabled("Clica na imagem acima para expandir em ecra inteiro.")
                end
            else
                imgui.Spacing()
                imgui.TextDisabled("Nenhuma print encontrada. Tira uma print com F8 e clica em Atualizar!")
            end

        elseif aba_atual == 9 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "CONFIGURACOES GERAIS")
            imgui.Separator()
            imgui.Text("Tecla para Abrir/Fechar o Menu:")
            imgui.SameLine()
            botaoSeletorTecla("menu_key", tecla_menu_str, 95)
            imgui.TextDisabled("Clica no botao acima e prime a nova tecla desejada.")
            imgui.Separator()
            imgui.Text("Posicao do texto (FPS/Ping) na tela:")
            imgui.SliderInt("Posicao X", pos_x, 0, 1920)
            imgui.SliderInt("Posicao Y", pos_y, 0, 1080)
            if imgui.Button("Resetar Posicao", imgui.ImVec2(140, 26)) then
                pos_x[0] = 20
                pos_y[0] = 300
            end
            imgui.Separator()
            if imgui.Button("Salvar Configuracoes", imgui.ImVec2(180, 32)) then
                salvarTudo(true)
            end
            imgui.SameLine()
            if imgui.Button("Recarregar Script", imgui.ImVec2(150, 32)) then
                thisScript():reload()
            end

        elseif aba_atual == 10 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "CREDITOS & CONTACTO")
            imgui.Separator()
            local result, meu_id = sampGetPlayerIdByCharHandle(PLAYER_PED)
            local nick_game = result and sampGetPlayerNickname(meu_id) or "Portuga"

            imgui.Text("Desenvolvido por:")
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "Portuga")

            imgui.Text("Nick no Game:")
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.0, 1.0, 1.0, 1.0), nick_game)

            imgui.Text("Discord Oficial:")
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "portuga192")

            imgui.Text("Versao do Sistema:")
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.0, 1.0, 1.0, 1.0), "2.6")

            imgui.Text("Ultima Atualizacao:")
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "13/12/2026")

            imgui.Spacing()
            if imgui.Button("Copiar Discord [portuga192]", imgui.ImVec2(210, 30)) then
                setClipboardText("portuga192")
                sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Discord {FF1A1A}portuga192 {FFFFFF}copiado!", -1)
            end
            imgui.Separator()
            imgui.TextDisabled("System Samp By Portuga // Todos os direitos reservados.")

        elseif aba_atual == 11 then
            imgui.TextColored(imgui.ImVec4(1.0, 0.80, 0.10, 1.0), "AREA PREMIUM // MODS EXCLUSIVOS VIP")
            imgui.Separator()

            if not vip_desbloqueado then
                imgui.Spacing()
                imgui.Text("Esta secao e exclusiva para membros com Codigo VIP.")
                imgui.TextDisabled("Adquire o teu codigo oficial com Portuga (Discord: portuga192).")
                imgui.Spacing()
                imgui.Text("Insere o Codigo VIP:")
                imgui.PushItemWidth(220)
                imgui.InputText("##codigo_vip_input", input_codigo_vip, 64, imgui.InputTextFlags.Password)
                imgui.PopItemWidth()

                if imgui.Button("Desbloquear Premium", imgui.ImVec2(180, 28)) then
                    local digitado = ffi.string(input_codigo_vip)
                    if digitado == CODIGO_VIP_MESTRE then
                        vip_desbloqueado = true
                        erro_vip_msg = false
                        salvarTudo(false)
                        sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Acesso Premium desbloqueado com sucesso!", -1)
                    else
                        erro_vip_msg = true
                    end
                end

                if erro_vip_msg then
                    imgui.Spacing()
                    imgui.TextColored(imgui.ImVec4(1.0, 0.2, 0.2, 1.0), "Codigo VIP invalido! Tenta novamente.")
                end
            else
                imgui.TextColored(imgui.ImVec4(0.2, 1.0, 0.2, 1.0), "Status: Acesso VIP Ativo!")
                imgui.Separator()

                -- Mod 1: Surf Fly / NoClip Deitado
                if imgui.Checkbox("Ativar Surf Fly (NoClip Deitado a Voar)", surf_fly_ativo) then
                    if surf_fly_ativo[0] then
                        surf_anim_ativa = false
                        sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Surf Fly ativado! Usa W/A/S/D, Espaco (Subir) e Shift (Descer).", -1)
                    else
                        desativarSurfFly()
                        sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Surf Fly desativado!", -1)
                    end
                end
                if surf_fly_ativo[0] then
                    imgui.PushItemWidth(200)
                    imgui.SliderFloat("Velocidade Surf Fly", surf_fly_vel, 0.2, 10.0, "%.1f")
                    imgui.PopItemWidth()
                    imgui.TextDisabled("Atravessa paredes e voa deitado (W/A/S/D + Espaco/Shift)")
                end

                imgui.Separator()

                -- Mod 2: Sprint / Corrida Melhorada
                if imgui.Checkbox("Corrida Turbo (Sprint Rapido)", sprint_rapido) then
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Corrida Turbo " .. (sprint_rapido[0] and "ativada!" or "desativada!"), -1)
                end

                -- Mod 3: Folego Infinito
                if imgui.Checkbox("Folego Infinito (Nadar sem perder oxigenio)", folego_infinito) then
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Folego Infinito " .. (folego_infinito[0] and "ativado!" or "desativado!"), -1)
                end

                imgui.Spacing()
                imgui.Separator()
                if imgui.Button("Guardar Definicoes VIP", imgui.ImVec2(180, 28)) then
                    salvarTudo(true)
                end
            end
        end
    imgui.EndChild()
    imgui.End()
end)

function processarSurfFly()
    if not vip_desbloqueado or not surf_fly_ativo[0] then
        if surf_anim_ativa then
            desativarSurfFly()
        end
        return
    end

    local ped = PLAYER_PED
    if not doesCharExist(ped) then return end

    if isCharInAnyCar(ped) then
        local car = storeCarCharIsInNoSave(ped)
        setCarCollision(car, false)
        local cx, cy, cz = getCarCoordinates(car)
        local camX, camY, camZ = getActiveCameraCoordinates()
        local pX, pY, pZ = getActiveCameraPointAt()
        local dx, dy = pX - camX, pY - camY
        local len = math.sqrt(dx * dx + dy * dy)
        if len > 0 then dx, dy = dx / len, dy / len end

        local vel = surf_fly_vel[0]
        if not sampIsChatInputActive() and not sampIsDialogActive() and not janela_aberta[0] then
            if isKeyDown(vkeys.VK_W) then cx = cx + dx * vel; cy = cy + dy * vel end
            if isKeyDown(vkeys.VK_S) then cx = cx - dx * vel; cy = cy - dy * vel end
            if isKeyDown(vkeys.VK_A) then cx = cx - dy * vel; cy = cy + dx * vel end
            if isKeyDown(vkeys.VK_D) then cx = cx + dy * vel; cy = cy - dx * vel end
            if isKeyDown(vkeys.VK_SPACE) then cz = cz + vel * 0.7 end
            if isKeyDown(vkeys.VK_LSHIFT) then cz = cz - vel * 0.7 end
        end

        setCarCoordinates(car, cx, cy, cz)
        setCarHeading(car, math.deg(math.atan2(-dx, dy)))
    else
        -- NoClip + Personagem deitado a voar (animacao de paraquedas / queda livre)
        setCharCollision(ped, false)
        setCharVelocity(ped, 0.0, 0.0, 0.0)

        if not isCharPlayingAnim(ped, "FALL_SKYDIVE") then
            requestAnimation("PARACHUTE")
            if hasAnimationLoaded("PARACHUTE") then
                taskPlayAnim(ped, "FALL_SKYDIVE", "PARACHUTE", 4.0, true, false, false, true, -1)
                surf_anim_ativa = true
            end
        end

        local px, py, pz = getCharCoordinates(ped)
        local camX, camY, camZ = getActiveCameraCoordinates()
        local pX, pY, pZ = getActiveCameraPointAt()
        local dx, dy, dz = pX - camX, pY - camY, pZ - camZ
        local len = math.sqrt(dx * dx + dy * dy)
        if len > 0 then dx, dy = dx / len, dy / len end

        local vel = surf_fly_vel[0]
        if not sampIsChatInputActive() and not sampIsDialogActive() and not janela_aberta[0] then
            if isKeyDown(vkeys.VK_W) then
                px = px + dx * vel
                py = py + dy * vel
                pz = pz + (dz * vel * 0.6)
            end
            if isKeyDown(vkeys.VK_S) then
                px = px - dx * vel
                py = py - dy * vel
                pz = pz - (dz * vel * 0.6)
            end
            if isKeyDown(vkeys.VK_A) then px = px - dy * vel; py = py + dx * vel end
            if isKeyDown(vkeys.VK_D) then px = px + dy * vel; py = py - dx * vel end
            if isKeyDown(vkeys.VK_SPACE) then pz = pz + vel * 0.7 end
            if isKeyDown(vkeys.VK_LSHIFT) then pz = pz - vel * 0.7 end
        end

        setCharCoordinatesNoOffset(ped, px, py, pz)
        setCharHeading(ped, math.deg(math.atan2(-dx, dy)))
    end
end

function main()
    while not isSampAvailable() do wait(100) end
    carregarTudo()
    aba_atual = 12
    verificarAtualizacao()
    proxima_verificacao = os.clock() + 300

    sampRegisterChatCommand("menu", alternarMenu)
    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Carregado {FF1A1A}By Portuga [v2.8]{FFFFFF}! Usa {FF1A1A}/menu {FFFFFF}ou aperta {FF1A1A}" .. tecla_menu_str .. "{FFFFFF}.", -1)

    while true do
        wait(0)

        -- Deteta o primeiro spawn da sessao e pergunta se deve recuperar a posicao.
        local jogador_ativo = doesCharExist(PLAYER_PED) and not isCharDead(PLAYER_PED)
        if jogador_ativo and not ultima_posicao_ultimo_spawn then
            ultima_posicao_ultimo_spawn = true
            ultima_posicao_decidida = false
            lua_thread.create(function() wait(2500); mostrarPerguntaUltimaPosicao() end)
        elseif not jogador_ativo then
            ultima_posicao_ultimo_spawn = false
        end
        if jogador_ativo and ultima_posicao_decidida and not ultima_posicao_dialog_aberta and os.clock() >= ultima_posicao_proxima_gravacao then
            guardarUltimaPosicao()
            ultima_posicao_proxima_gravacao = os.clock() + 3
        end

        -- Revalida periodicamente para impedir que uma versao antiga continue ativa.
        if not verificacao_em_andamento and os.clock() >= proxima_verificacao then
            verificarAtualizacao()
            proxima_verificacao = os.clock() + 300
        end

        if atualizacao_ok then
        if pedido_apagar_print then
            pedido_apagar_print = false
            apagarPrintAtual()
        end

        contador_frames = contador_frames + 1
        local agora = os.clock()
        if agora - ultimo_tempo_fps >= 0.5 then
            fps_atual = math.floor(contador_frames / (agora - ultimo_tempo_fps))
            contador_frames = 0
            ultimo_tempo_fps = agora
        end

        if widescreen_ativo[0] then
            memory.setuint8(0x6FF420, 0xC3, true)
            memory.setfloat(0xC3EFA4, aspect_ratio[0], true)
        end

        -- Correr em interiores: força o estado de sprint quando o jogador
        -- mantém a tecla de corrida pressionada dentro de um interior.
        if correr_interiores[0] and doesCharExist(PLAYER_PED) and not isCharInAnyCar(PLAYER_PED) then
            local interior = getCharActiveInterior(PLAYER_PED)
            if interior ~= 0 and not sampIsChatInputActive() and not sampIsDialogActive() and not janela_aberta[0] then
                if isKeyDown(vkeys.VK_SPACE) or isKeyDown(vkeys.VK_LSHIFT) then
                    setGameKeyState(16, 255)
                end
            end
        end

        -- Processar Mods VIP
        if vip_desbloqueado then
            processarSurfFly()
            if sprint_rapido[0] then
                setPlayerNeverGetsTired(PLAYER_HANDLE, true)
                setCharAnimSpeed(PLAYER_PED, "RUN_PLAYER", 1.45)
                setCharAnimSpeed(PLAYER_PED, "SPRINT_CIVI", 1.45)
            end
            if folego_infinito[0] then
                setPlayerNeverGetsTired(PLAYER_HANDLE, true)
                memory.setfloat(0xB7CDE0, 3999.0, true)
            end
        end

        -- Fallback Damager Info caso SAMP.lua nao esteja instalado
        if not ok_sampev and damager_info[0] and doesCharExist(PLAYER_PED) then
            local hp = getCharHealth(PLAYER_PED)
            local ap = getCharArmour(PLAYER_PED)
            if vida_anterior ~= nil and colete_anterior ~= nil then
                local diff_hp = vida_anterior - hp
                local diff_ap = colete_anterior - ap
                local total_perdido = (diff_hp > 0 and diff_hp or 0) + (diff_ap > 0 and diff_ap or 0)
                if total_perdido > 0 and total_perdido < 200 then
                    ultimo_dano_texto = string.format("{FF1A1A}- %d HP/AP", total_perdido)
                    tempo_dano = agora + 3.0
                end
            end
            vida_anterior = hp
            colete_anterior = ap
        end

        if autologin_ativo[0] and not ja_logou_sessao and sampIsDialogActive() then
            local senha_salva = ffi.string(input_senha)
            if senha_salva ~= "" then
                local estilo = sampGetCurrentDialogType()
                local titulo = string.lower(sampGetDialogCaption() or "")
                local texto = string.lower(sampGetDialogText() or "")
                local eh_login = (estilo == 3) or (estilo == 1 and (titulo:find("login") or titulo:find("senha") or titulo:find("passe") or titulo:find("conta") or texto:find("senha") or texto:find("passe") or texto:find("password")))
                if eh_login then
                    wait(500)
                    sampSetCurrentDialogEditboxText(senha_salva)
                    wait(150)
                    local id_dialogo = sampGetCurrentDialogId()
                    sampSendDialogResponse(id_dialogo, 1, 0, senha_salva)
                    sampCloseCurrentDialogWithButton(1)
                    ja_logou_sessao = true
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Auto-Login efetuado com sucesso!", -1)
                end
            end
        end

        if capturando_tecla ~= nil then
            for k = 1, 254 do
                if k ~= 1 and k ~= vkeys.VK_ESCAPE and wasKeyPressed(k) then
                    local nome_k = vkeys.id_to_name(k)
                    if nome_k then
                        if capturando_tecla == "bind" then tecla_bind_str = nome_k
                        elseif capturando_tecla == "autocmd" then tecla_auto_str = nome_k
                        elseif capturando_tecla == "spam_atv" then tecla_spam_atv_str = nome_k
                        elseif capturando_tecla == "spam_trg" then tecla_spam_trg_str = nome_k
                        elseif capturando_tecla == "reconnect" then tecla_reconnect_str = nome_k
                        elseif capturando_tecla == "menu_key" then
                            tecla_menu_str = nome_k
                            salvarTudo(false)
                            sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Nova tecla do menu definida: {FF1A1A}" .. tecla_menu_str, -1)
                        end
                        capturando_tecla = nil
                        break
                    end
                end
            end
        else
            local key_menu = vkeys.name_to_id(tecla_menu_str)
            if key_menu and wasKeyPressed(key_menu) then
                alternarMenu()
            end
        end

        if isKeyDown(vkeys.VK_LCONTROL) and wasKeyPressed(vkeys.VK_R) then thisScript():reload() end
        if janela_aberta[0] and wasKeyPressed(vkeys.VK_ESCAPE) then
            if zoom_print then
                zoom_print = false
            else
                janela_aberta[0] = false
                capturando_tecla = nil
            end
        end

        if not sampIsChatInputActive() and not sampIsDialogActive() and not janela_aberta[0] then
            if tecla_reconnect_str ~= "" then
                local key_rec = vkeys.name_to_id(tecla_reconnect_str)
                if key_rec and wasKeyPressed(key_rec) then
                    ja_logou_sessao = false
                    sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}A reconectar ao servidor...", -1)
                    lua_thread.create(function()
                        sampDisconnectWithReason(0)
                        wait(500)
                        sampSetGamestate(1)
                    end)
                end
            end

            for _, b in ipairs(binds) do
                if b.ativo then
                    local key_code = vkeys.name_to_id(b.tecla)
                    if key_code and wasKeyPressed(key_code) then sampSendChat(b.comando) end
                end
            end

            for _, ac in ipairs(auto_cmds) do
                if ac.tecla ~= "" then
                    local key_code = vkeys.name_to_id(ac.tecla)
                    if key_code and wasKeyPressed(key_code) then
                        ac.ativo = not ac.ativo
                        if ac.ativo then
                            sampSendChat(ac.comando)
                            ac.proximo_envio = agora + ((ac.minutos * 60) + ac.segundos)
                        end
                    end
                end
            end

            for _, sp in ipairs(auto_spams) do
                if sp.tecla_ativar ~= "" then
                    local key_code = vkeys.name_to_id(sp.tecla_ativar)
                    if key_code and wasKeyPressed(key_code) then
                        sp.ativo = not sp.ativo
                        if sp.ativo then
                            sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Auto-Spam ON: {FF1A1A}" .. sp.tecla_spamar, -1)
                        else
                            sampAddChatMessage("{FF1A1A}[System Samp] {FFFFFF}Auto-Spam OFF: {FF1A1A}" .. sp.tecla_spamar, -1)
                            local target_code = vkeys.name_to_id(sp.tecla_spamar)
                            if target_code then
                                setVirtualKeyDown(target_code, false)
                                setGameKeyState(1, 0)
                                if mapa_gta[target_code] then setGameKeyState(mapa_gta[target_code], 0) end
                            end
                        end
                    end
                end
            end

            for _, sp in ipairs(auto_spams) do
                if sp.ativo then
                    local target_code = vkeys.name_to_id(sp.tecla_spamar)
                    if target_code then
                        local ciclo = (math.floor(agora * 25) % 2 == 0)
                        setVirtualKeyDown(target_code, ciclo)
                        if target_code == vkeys.VK_UP then
                            setGameKeyState(1, ciclo and -128 or 0)
                        elseif mapa_gta[target_code] then
                            setGameKeyState(mapa_gta[target_code], ciclo and 255 or 0)
                        end
                    end
                end
            end
        end

        for _, ac in ipairs(auto_cmds) do
            if ac.ativo and agora >= ac.proximo_envio then
                sampSendChat(ac.comando)
                ac.proximo_envio = agora + ((ac.minutos * 60) + ac.segundos)
            end
        end

        local linhas_hud = {}
        if mostrar_fps[0] then table.insert(linhas_hud, string.format("{FF1A1A}FPS: {FFFFFF}%d", fps_atual)) end
        if mostrar_ping[0] then
            local result, meu_id = sampGetPlayerIdByCharHandle(PLAYER_PED)
            if result then table.insert(linhas_hud, string.format("{FF1A1A}PING: {FFFFFF}%d ms", sampGetPlayerPing(meu_id))) end
        end
        if mostrar_status[0] then
            table.insert(linhas_hud, string.format("{FF1A1A}HP: {FFFFFF}%d  {FF1A1A}AP: {FFFFFF}%d", getCharHealth(PLAYER_PED), getCharArmour(PLAYER_PED)))
        end
        if #linhas_hud > 0 then
            renderFontDrawText(fonte, table.concat(linhas_hud, "   |   "), pos_x[0], pos_y[0], 0xFFFFFFFF)
        end

        if damager_info[0] and agora < tempo_dano and ultimo_dano_texto ~= "" then
            local sw, sh = getScreenResolution()
            renderFontDrawText(fonte_dano, ultimo_dano_texto, (sw / 2) - 85, (sh / 2) + 55, 0xFFFFFFFF)
        end
        end -- fim do bloqueio enquanto nao estiver atualizado
    end
end
