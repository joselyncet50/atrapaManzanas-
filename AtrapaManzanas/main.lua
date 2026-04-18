display.setStatusBar(display.HiddenStatusBar)

local CX, CY = display.contentCenterX, display.contentCenterY
local W, H = display.contentWidth, display.contentHeight
math.randomseed(os.time())

local fondo = display.newImageRect("gato1.jpeg", W, H)
fondo.x, fondo.y = CX, CY

local minSide = math.min(W, H)
local SAFE_MARGIN = math.floor(minSide * 0.06)

local gatoSize = math.floor(minSide * 0.25)
local pescadoSize = math.floor(minSide * 0.16)
local HIT_PAD = math.floor(minSide * 0.02)

-- CONFIGURACIÓN DE JUEGO
local lives = 3
local maxLives = 5
local score = 0
local timeLeft = 20
local metaPescados = 10
local nivelDificultad = 1
local gameActive = true

-- VELOCIDAD CALIBRADA (Dificultad equilibrada)
local baseSpeed = math.floor(minSide * 0.022) -- Aumentado para que no sea lento
local currentSpeed = baseSpeed * 1.8         -- El primero cae con impulso

---------------------------------------------------------
-- UI (INTERFAZ)
---------------------------------------------------------
local scoreTxt = display.newText({
    text = "Pescados: 0/" .. metaPescados,
    x = SAFE_MARGIN,
    y = SAFE_MARGIN,
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.05)
})
scoreTxt.anchorX, scoreTxt.anchorY = 0, 0
scoreTxt:setFillColor(1)

local livesTxt = display.newText({
    text = "Vidas: " .. lives,
    x = SAFE_MARGIN,
    y = SAFE_MARGIN + math.floor(minSide * 0.07),
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.04)
})
livesTxt.anchorX, livesTxt.anchorY = 0, 0
livesTxt:setFillColor(1, 0.2, 0.2)

local timerTxt = display.newText({
    text = "Tiempo: " .. timeLeft,
    x = W - SAFE_MARGIN, 
    y = SAFE_MARGIN,
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.05)
})
timerTxt.anchorX = 1 
timerTxt.anchorY = 0
timerTxt:setFillColor(0.2, 0.8, 0.2)

---------------------------------------------------------
-- FUNCIONES LÓGICAS
---------------------------------------------------------
local function updateTimer()
    timerTxt.text = "Tiempo: " .. timeLeft
    if timeLeft <= 5 then timerTxt:setFillColor(1, 0, 0)
    elseif timeLeft <= 10 then timerTxt:setFillColor(1, 0.5, 0)
    else timerTxt:setFillColor(0.2, 0.8, 0.2) end
end

local function updateLives()
    livesTxt.text = "Vidas: " .. lives
    if lives <= 1 then livesTxt:setFillColor(1, 0, 0) end
end

local function gameOver()
    gameActive = false
    local gameOverText = display.newText({text="GAME OVER", x=CX, y=CY-50, font=native.systemFontBold, fontSize=math.floor(minSide*0.1)})
    gameOverText:setFillColor(1,0,0)
    
    local function restartGame()
        Runtime:removeEventListener("tap", restartGame)
        display.remove(gameOverText)
        score, lives, timeLeft = 0, maxLives, 20
        metaPescados, nivelDificultad = 10, 1
        currentSpeed = baseSpeed * 1.8
        updateLives(); updateTimer();
        scoreTxt.text = "Pescados: 0/" .. metaPescados
        livesTxt:setFillColor(1, 0.2, 0.2)
        gameActive = true
        resetPescadoPosition()
    end
    timer.performWithDelay(500, function() Runtime:addEventListener("tap", restartGame) end)
end

local function updateScore()
    scoreTxt.text = "Pescados: " .. score .. "/" .. metaPescados
    
    -- Aceleración constante para que sea difícil
    currentSpeed = baseSpeed + (score * 0.65) 
    
    if score >= metaPescados then
        if nivelDificultad == 1 then
            nivelDificultad = 2
            metaPescados = 20
            timeLeft = 20
            currentSpeed = baseSpeed * 2.2 -- Nivel 2 empieza más rápido
            
            local levelText = display.newText({text="¡NIVEL 2: META 20!", x=CX, y=CY, font=native.systemFontBold, fontSize=math.floor(minSide*0.08)})
            levelText:setFillColor(1, 1, 0)
            transition.to(levelText, { time=1500, alpha=0, onComplete=function() display.remove(levelText) end})
            
            updateScore()
            updateTimer()
        else
            local winText = display.newText({text="¡MAESTRO GATUNO!", x=CX, y=CY, font=native.systemFontBold, fontSize=math.floor(minSide*0.1)})
            winText:setFillColor(0, 1, 0)
            timer.performWithDelay(2000, function() display.remove(winText); gameOver() end)
        end
    end
end

---------------------------------------------------------
-- PERSONAJES Y MOVIMIENTO
---------------------------------------------------------
local gatoGroup = display.newGroup()
gatoGroup.x, gatoGroup.y = CX, H - gatoSize/2 - SAFE_MARGIN
local gatoA = display.newImageRect(gatoGroup, "gato-a.png", gatoSize, gatoSize)
local gatoB = display.newImageRect(gatoGroup, "gato-b.png", gatoSize, gatoSize)
gatoB.alpha = 0

timer.performWithDelay(200, function()
    if gatoA.alpha == 1 then gatoA.alpha, gatoB.alpha = 0, 1 else gatoA.alpha, gatoB.alpha = 1, 0 end
end, 0)

local pescado = display.newImageRect("pescado.png", pescadoSize, pescadoSize)
local pescadoBusy = false

function resetPescadoPosition()
    if not gameActive then return end
    pescado.x = math.random(SAFE_MARGIN + 20, W - SAFE_MARGIN - 20)
    pescado.y = -pescadoSize
    pescado.fill = { type="image", filename="pescado.png" }
    pescadoBusy = false
end
resetPescadoPosition()

local function hit(obj1, obj2)
    local dx, dy = obj1.x - obj2.x, obj1.y - obj2.y
    -- Ajustado el radio de colisión para que sea un poquito más preciso
    return math.sqrt(dx*dx + dy*dy) < ((obj1.width * 0.3) + (obj2.width * 0.3))
end

local function comerPescado()
    if not gameActive or pescadoBusy then return end
    pescadoBusy = true
    score = score + 1
    updateScore()
    
    pescado.fill = { type="image", filename="pescado2.png" }
    transition.to(pescado, { time=100, xScale=1.2, yScale=1.2, onComplete=function()
        transition.to(pescado, { time=100, xScale=1, yScale=1 })
    end})

    timer.performWithDelay(350, function() resetPescadoPosition() end)
end

---------------------------------------------------------
-- CONTROLES Y BUCLE
---------------------------------------------------------
local targetX = CX
Runtime:addEventListener("enterFrame", function()
    if not gameActive then return end
    
    -- El gato se mueve fluido pero tienes que ser rápido
    gatoGroup.x = gatoGroup.x + (targetX - gatoGroup.x) * 0.15
    gatoGroup.rotation = (targetX - gatoGroup.x) * 0.25

    if not pescadoBusy then
        pescado.y = pescado.y + currentSpeed
        if pescado.y > H + pescadoSize then
            lives = lives - 1
            updateLives()
            if lives <= 0 then gameOver() else resetPescadoPosition() end
        elseif hit(gatoGroup, pescado) then
            comerPescado()
        end
    end
end)

Runtime:addEventListener("touch", function(event)
    if gameActive then targetX = event.x end
    return true
end)

timer.performWithDelay(1000, function()
    if gameActive then
        timeLeft = timeLeft - 1
        updateTimer()
        if timeLeft <= 0 then gameOver() end
    end
end, 0)