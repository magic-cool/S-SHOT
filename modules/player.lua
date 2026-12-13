local tick = require("libraries.tick")

local player = {}

function player.load()
    player.sprite = love.graphics.newImage("assets/art/Player.png")
    player.bulletSprite = love.graphics.newImage("assets/art/Bullet.png")
    player.effectSprite = love.graphics.newImage("assets/art/Effect.png")

    player.fireSound = love.audio.newSource("assets/sfx/fire_basic.ogg", "static")
    player.destroySound = love.audio.newSource("assets/sfx/bullet_destroy.ogg", "static")

    player.x = love.graphics.getWidth() / 2
    player.y = love.graphics.getHeight() / 2
    player.speed = 280
    player.rotation = 0
    player.scale = 0.12 -- Scales down the huge PNGs to a clean arcade size
    player.radius = (player.sprite:getWidth() * player.scale) / 2

    player.lives = 5
    player.invulnerable = false

    player.bullets = {}
    player.effects = {}
    player.bulletSpeed = 650
    player.fireRate = 0.18
    player.canFire = true
end

function player.takeDamage()
    if player.invulnerable or player.lives <= 0 then return end

    player.lives = player.lives - 1
    player.invulnerable = true
    player.spawnEffect(player.x, player.y)
    player.destroySound:clone():play()

    -- 1 second of invulnerability after getting hit
    tick.delay(function()
        player.invulnerable = false
    end, 1.0)
end

function player.spawnEffect(x, y)
    local eff = { x = x, y = y, active = true }
    table.insert(player.effects, eff)
    tick.delay(function()
        eff.active = false
    end, 0.1)
end

function player.shoot()
    if not player.canFire or player.lives <= 0 then return end

    player.canFire = false
    tick.delay(function()
        player.canFire = true
    end, player.fireRate)

    local angle = player.rotation
    table.insert(player.bullets, {
        x = player.x + math.cos(angle) * (player.radius + 6),
        y = player.y + math.sin(angle) * (player.radius + 6),
        dx = math.cos(angle) * player.bulletSpeed,
        dy = math.sin(angle) * player.bulletSpeed,
        angle = angle
    })

    player.fireSound:clone():play()
end

function player.update(dt)
    if player.lives <= 0 then return end

    -- 8-directional WASD / Arrow movement
    local moveX, moveY = 0, 0
    if love.keyboard.isDown("a", "left")  then moveX = moveX - 1 end
    if love.keyboard.isDown("d", "right") then moveX = moveX + 1 end
    if love.keyboard.isDown("w", "up")    then moveY = moveY - 1 end
    if love.keyboard.isDown("s", "down")  then moveY = moveY + 1 end

    if moveX ~= 0 and moveY ~= 0 then
        local len = math.sqrt(moveX * moveX + moveY * moveY)
        moveX, moveY = moveX / len, moveY / len
    end

    local w, h = love.graphics.getDimensions()
    player.x = math.max(player.radius, math.min(w - player.radius, player.x + moveX * player.speed * dt))
    player.y = math.max(player.radius, math.min(h - player.radius, player.y + moveY * player.speed * dt))

    -- Aim toward mouse cursor
    local mx, my = love.mouse.getPosition()
    player.rotation = math.atan2(my - player.y, mx - player.x)

    -- Hold Left Mouse Button or Space to fire
    if love.mouse.isDown(1) or love.keyboard.isDown("space") then
        player.shoot()
    end

    -- Update bullets
    for i = #player.bullets, 1, -1 do
        local b = player.bullets[i]
        b.x = b.x + b.dx * dt
        b.y = b.y + b.dy * dt

        if b.x < 0 or b.x > w or b.y < 0 or b.y > h then
            player.spawnEffect(b.x, b.y)
            player.destroySound:clone():play()
            table.remove(player.bullets, i)
        end
    end

    -- Clean up expired effects
    for i = #player.effects, 1, -1 do
        if not player.effects[i].active then
            table.remove(player.effects, i)
        end
    end
end

function player.draw()
    -- Draw bullets
    local bw, bh = player.bulletSprite:getDimensions()
    for _, b in ipairs(player.bullets) do
        love.graphics.draw(player.bulletSprite, b.x, b.y, b.angle, player.scale, player.scale, bw / 2, bh / 2)
    end

    -- Draw impact effects
    local ew, eh = player.effectSprite:getDimensions()
    for _, eff in ipairs(player.effects) do
        love.graphics.draw(player.effectSprite, eff.x, eff.y, 0, player.scale, player.scale, ew / 2, eh / 2)
    end

    -- Flash player slightly when invulnerable
    if player.invulnerable then
        love.graphics.setColor(1, 1, 1, 0.45)
    else
        love.graphics.setColor(1, 1, 1, 1)
    end

    local pw, ph = player.sprite:getDimensions()
    love.graphics.draw(player.sprite, player.x, player.y, player.rotation, player.scale, player.scale, pw / 2, ph / 2)
    love.graphics.setColor(1, 1, 1, 1)
end

return player
