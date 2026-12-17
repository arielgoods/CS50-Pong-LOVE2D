
--[[
    CS50 2D
    Pong Remake

    pong-10
    "The Victory Update"

    -- Main Program --
]]

push = require 'push'
Class = require 'class'

require 'Objects.Paddle'
require 'Objects.Ball'

WINDOW_WIDTH = 1280
WINDOW_HEIGHT = 720

VIRTUAL_WIDTH = 432
VIRTUAL_HEIGHT = 243

PADDLE_SPEED = 300
AI_SPEED = 180

smashStates = nil

function resetSmashStates()
    smashStates = {
        [1] = { ready = true, touches = 0 },
        [2] = { ready = true, touches = 0 }
    }
end

function recordSmashTouch(playerNumber)
    smashState = smashStates[playerNumber]
    if not smashState.ready then
        smashState.touches = smashState.touches + 1
        if smashState.touches >= 5 then
            smashState.ready = true
            smashState.touches = 0
        end
    end
end

function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    love.window.setTitle('Pong')

    math.randomseed(os.time())

    smallFont = love.graphics.newFont('Fonts/font.ttf', 8)
    largeFont = love.graphics.newFont('Fonts/font.ttf', 16)
    scoreFont = love.graphics.newFont('Fonts/font.ttf', 32)
    love.graphics.setFont(smallFont)

    love.window.setMode(WINDOW_WIDTH, WINDOW_HEIGHT, {
        resizable = true,
        fullscreen = false,
        vsync = true
    })

    push.setupScreen(VIRTUAL_WIDTH, VIRTUAL_HEIGHT, { upscale = 'normal' })

    player1Score = 0
    player2Score = 0
    resetSmashStates()

    -- Player who gets to serve
    servingPlayer = 1

    player1 = Paddle(10, 30, 5, 30)
    player2 = Paddle(VIRTUAL_WIDTH - 10, VIRTUAL_HEIGHT - 30, 5, 30 )
    ball = Ball(VIRTUAL_WIDTH / 2 - 2, VIRTUAL_HEIGHT / 2 - 2, 4, 4)
    ballCenter = ball.y + ball.height / 2
    paddleCenter = player2.y + player2.height / 2
    serveTimer = 0

    gameState = 'start'
end

function love.resize(w, h)
    push.resize(w, h)
end


function love.update(dt)
    -- Serve the ball to the player who won the last point
    if gameState == 'serve' then
        ball.dy = math.random(2) == 1 and -80 or 80

        if servingPlayer == 1 then
            ball.dx = math.random(140, 200)
        else
            ball.dx = -math.random(140, 200)
            serveTimer = serveTimer + dt
            if serveTimer >= 2 then
                gameState = 'play'
            end
        end

    elseif gameState == 'play' then
        if ball:collides(player1) then
            player1Smash = smashStates[1]
            if player1Smash.ready and love.keyboard.isDown('x') then
                ball.dx = -ball.dx * 1.30
                ball.dy = ball.dy * 1.30
                player1Smash.ready = false
                player1Smash.touches = 0
            else
                ball.dx = -ball.dx * 1.10
                ball.dy = ball.dy * 1.10
            end
            recordSmashTouch(2)
            love.audio.newSource('Audio/hit.wav', 'static'):play()
            ball.x = player1.x + 5
        end
        if ball:collides(player2) then
            player2Smash = smashStates[2]
            if player2Smash.ready and math.random(4) == 1 then
                ball.dx = -ball.dx * 1.30
                ball.dy = ball.dy * 1.30
                player2Smash.ready = false
                player2Smash.touches = 0
            else
                ball.dx = -ball.dx * 1.10
                ball.dy = ball.dy * 1.10
            end
            recordSmashTouch(1)
            love.audio.newSource('Audio/hit.wav', 'static'):play()
            ball.x = player2.x - 4
        end

        if ball.y <= 0 then
            ball.y = 0
            ball.dy = -ball.dy
            love.audio.newSource('Audio/hit.wav', 'static'):play()
        end

        if ball.y >= VIRTUAL_HEIGHT - 4 then
            ball.y = VIRTUAL_HEIGHT - 4
            ball.dy = -ball.dy
            love.audio.newSource('Audio/hit.wav', 'static'):play()
        end

        -- Player 2 scores: Player 2 gets the serve
        if ball.x < 0 then
            servingPlayer = 2
            player2Score = player2Score + 1

            if player2Score == 5 then
                winningPlayer = 2
                gameState = 'done'
                love.audio.newSource('Audio/lose.mp3', 'static'):play()
            else
                gameState = 'serve'
                serveTimer = 0
                ball:reset()
                love.audio.newSource('Audio/point.wav', 'static'):play()
            end
            
        end

        -- Player 1 scores: Player 1 gets the serve
        if ball.x > VIRTUAL_WIDTH then
            servingPlayer = 1
            player1Score = player1Score + 1

            if player1Score == 5 then
                winningPlayer = 1
                gameState = 'done'
                love.audio.newSource('Audio/win.wav', 'static'):play()
            else
                gameState = 'serve'
                serveTimer = 0
                ball:reset()
                love.audio.newSource('Audio/point.wav', 'static'):play()
            end
            
        end
    end

    -- Player 1 movement
    if love.keyboard.isDown('up') then
        player1.dy = -PADDLE_SPEED
    elseif love.keyboard.isDown('down') then
        player1.dy = PADDLE_SPEED
    else
        player1.dy = 0
    end

    -- Basic AI: follow the ball when it is moving toward Player 2.
    if gameState == 'play' and ball.dx > 0 then
        ballCenter = ball.y + ball.height / 2
        paddleCenter = player2.y + player2.height / 2

        if ballCenter < paddleCenter - 10 then
            player2.dy = -AI_SPEED
        elseif ballCenter > paddleCenter + 10 then
            player2.dy = AI_SPEED 
        else
            player2.dy = 0
        end
    else
        player2.dy = 0
    end

    if gameState == 'play' then
        ball:update(dt)
    end

    player1:update(dt)
    player2:update(dt)

end

function love.keypressed(key)

    if key == 'escape' then
        love.event.quit()

    elseif key == 'space' then

        if gameState == 'start' then
            gameState = 'serve'
            serveTimer = 0

        elseif gameState == 'serve' and servingPlayer == 1 then
            gameState = 'play'

        elseif gameState == 'done' then
            gameState = 'serve'
            serveTimer = 0

            ball:reset()

            player1Score = 0
            player2Score = 0
            resetSmashStates()

            if winningPlayer == 1 then
                servingPlayer = 1
            else
                servingPlayer = 2
            end
        end
    end
end

function love.draw()

    push.start()

    love.graphics.clear(40/255, 45/255, 52/255, 255/255)

    love.graphics.setFont(smallFont)

    displayScore()

    if gameState == 'start' then
        love.graphics.setFont(smallFont)
        love.graphics.printf('Welcome to Pong!', 0, 10, VIRTUAL_WIDTH, 'center')
        love.graphics.printf('Press Space to begin!', 0, 20, VIRTUAL_WIDTH, 'center')

    elseif gameState == 'serve' then
        love.graphics.setFont(smallFont)
        love.graphics.printf('Player ' .. tostring(servingPlayer) .. "'s serve!",
            0, 10, VIRTUAL_WIDTH, 'center')

        if servingPlayer == 1 then
            love.graphics.printf('Press Space to serve!', 0, 20, VIRTUAL_WIDTH, 'center')
        else
            love.graphics.printf('Wait for player 2 to serve!', 0, 20, VIRTUAL_WIDTH, 'center')
        end

    elseif gameState == 'play' then
        -- No UI messages during play

    elseif gameState == 'done' then
        love.graphics.setFont(largeFont)
        love.graphics.printf('Player ' .. tostring(winningPlayer) .. ' wins!',
            0, 10, VIRTUAL_WIDTH, 'center')
        love.graphics.setFont(smallFont)
        love.graphics.printf('Press Space to restart or press Esc to exit the game!', 0, 30, VIRTUAL_WIDTH, 'center')
    end

    player1:render()
    player2:render()
    ball:render()

    drawSmashStatus(1, 10, 10, 'left')
    drawSmashStatus(2, VIRTUAL_WIDTH - 100, VIRTUAL_WIDTH - 90, 'right')

    displayFPS()

    push.finish()
end

function drawSmashStatus(playerNumber, textX, barX, alignment)
    smashState = smashStates[playerNumber]
    text = smashState.ready
        and 'P' .. playerNumber .. ' Smash Ready'
        or 'P' .. playerNumber .. ' Smash ' .. smashState.touches .. '/5'
    barWidth = 80
    barY = VIRTUAL_HEIGHT - 8
    progress = smashState.ready and 1 or smashState.touches / 5

    love.graphics.setFont(smallFont)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(text, textX, VIRTUAL_HEIGHT - 20, 90, alignment)
    love.graphics.setColor(0.25, 0.25, 0.25, 1)
    love.graphics.rectangle('fill', barX, barY, barWidth, 3)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle('fill', barX, barY, barWidth * progress, 3)
end

function displayFPS()
    love.graphics.setFont(smallFont)
    love.graphics.setColor(0, 255, 0, 255)
    love.graphics.print('FPS: ' .. tostring(love.timer.getFPS()), 10, 10)
    love.graphics.setColor(1, 1, 1, 1)
end

function displayScore()
    love.graphics.setFont(scoreFont)

    love.graphics.print(tostring(player1Score), VIRTUAL_WIDTH / 2 - 50,
        VIRTUAL_HEIGHT / 3)

    love.graphics.print(tostring(player2Score), VIRTUAL_WIDTH / 2 + 30,
        VIRTUAL_HEIGHT / 3)
end
