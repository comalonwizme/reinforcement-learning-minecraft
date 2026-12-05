const mineflayer = require('mineflayer')

const HOST = process.env.MC_HOST || 'localhost'
const PORT = Number(process.env.MC_PORT || 25565)
const COUNT = Number(process.env.BOT_COUNT || 3)
const ACTIONS = ['forward', 'back', 'left', 'right', 'jump', null]

function startBot (i, retryMs = 5000) {
    const name = `bot${i}`
    const bot = mineflayer.createBot({
        host: HOST, port: PORT, username: name,
        version: '1.20.4', auth: 'offline', viewDistance: 'tiny'
    })
    let timer = null

    bot.once('spawn', () => {
        console.log(`[${name}] spawned at ${bot.entity.position}`)
        retryMs = 5000
        timer = setInterval(() => {
            bot.clearControlStates()
            const a = ACTIONS[Math.floor(Math.random() * ACTIONS.length)]
            if (a) bot.setControlState(a, true)
                bot.look(bot.entity.yaw + (Math.random() - 0.5) * Math.PI / 2, 0, true)
            }, 500)
    })
        
    bot.on('kicked', (r) => console.log(`[${name}] kicked:`, JSON.stringify(r)))
    bot.on('error', (e) => console.log(`[${name}] error:`, e.message))
    bot.on('end', (r) => {
        clearInterval(timer)
        console.log(`[${name}] disconnected (${r}), retry in ${retryMs / 1000}s`)
        setTimeout(() => startBot(i, Math.min(retryMs * 2, 60000)), retryMs)
    })
}

for (let i = 0; i < COUNT; i++) setTimeout(() => startBot(i), i * 1000)