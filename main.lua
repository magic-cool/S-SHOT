local tick = require("libraries.tick")
local player = require("modules.player")

local enemies = {}
local enemySprite
local enemyScale = 0.12
local score = 0
local gameOver = false

local function spawnEnemy()
    if gameOver then return end

    local w, h = love.graphics.getDimensions()
    local side = love.math.random(1, 4)
    local x, y = 0, 0

    if side == 1 then x, y = love.math.random(0, w), -20
    elseif side == 2 then x, y = love.math.random(0, w), h + 20
    elseif side == 3 then x, y = -20, love.math.random(0, h)
    else x, y = w + 20, love.math.random(0, h) end

    table.insert(enemies, { x = x, y = y, speed = 110 })
end

local function resetGame()
    enemies = {}
    score = 0
    gameOver = false
    player.load()
end

function love.load()
    love.window.setTitle("S-SHOT")
    enemySprite = love.graphics.newImage("assets/art/enemies/square.png")
    resetGame()

    tick.recur(spawnEnemy, 1.3)
end

function love.keypressed(key)
    if gameOver and key == "r" then
        resetGame()
    end
end

function love.update(dt)
    tick.update(dt)
    if gameOver then return end

    player.update(dt)

    local enemyRadius = (enemySprite:getWidth() * enemyScale) / 2

    for ei = #enemies, 1, -1 do
        local e = enemies[ei]
        local angle = math.atan2(player.y - e.y, player.x - e.x)
        e.x = e.x + math.cos(angle) * e.speed * dt
        e.y = e.y + math.sin(angle) * e.speed * dt

        -- Check if enemy hits the player
        local playerDist = math.sqrt((player.x - e.x)^2 + (player.y - e.y)^2)
        if playerDist < (player.radius + enemyRadius) then
            player.takeDamage()
            table.remove(enemies, ei)
            if player.lives <= 0 then
                gameOver = true
            end
            goto continue
        end

        -- Check bullet collisions against this enemy
        for bi = #player.bullets, 1, -1 do
            local b = player.bullets[bi]
            local dist = math.sqrt((b.x - e.x)^2 + (b.y - e.y)^2)

            if dist < (enemyRadius + 6) then
                player.spawnEffect(b.x, b.y)
                player.destroySound:clone():play()
                table.remove(player.bullets, bi)
                table.remove(enemies, ei)
                score = score + 10
                break
            end
        end

        ::continue::
    end
end

function love.draw()
    -- Draw enemies
    local ew, eh = enemySprite:getDimensions()
    for _, e in ipairs(enemies) do
        love.graphics.draw(enemySprite, e.x, e.y, 0, enemyScale, enemyScale, ew / 2, eh / 2)
    end

    -- Draw player, bullets, and effects
    player.draw()

    -- Scoreboard & Lives HUD
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print("SCORE: " .. score, 16, 16, 0, 1.4, 1.4)
    love.graphics.print("LIVES: " .. player.lives .. " / 5", 16, 44, 0, 1.4, 1.4)

    -- Game Over overlay
    if gameOver then
        local w, h = love.graphics.getDimensions()
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", 0, 0, w, h)

        love.graphics.setColor(1, 0.25, 0.35, 1)
        love.graphics.printf("GAME OVER", 0, h / 2 - 40, w, "center", 0, 1.5, 1.5)

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("Final Score: " .. score .. "\nPress R to Restart", 0, h / 2 + 10, w, "center", 0, 1.2, 1.2)
    end
end
