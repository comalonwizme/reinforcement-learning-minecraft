const mineflayer = require('mineflayer')
const { connectBrain } = require('./brain')

const HOST = process.env.MC_HOST || '127.0.0.1'
const PORT = Number(process.env.MC_PORT || 25565)
const COUNT = Number(process.env.BOT_COUNT || 3)

function startBot (i, retryMs = 5000) {
    const name = `bot${i}`
    const state = { ended: false, ws: null }

    const bot = mineflayer.createBot({
        host: HOST,
        port: PORT,
        username: name,
        version: '1.20.4',
        auth: 'offline',
        viewDistance: 'tiny'
    })

    bot.once('spawn', () => {
        console.log(`[${name}] spawned at ${bot.entity.position}`)
        retryMs = 5000
        connectBrain(bot, i, state)
    })

    bot.on('kicked', (r) => console.log(`[${name}] kicked:`, JSON.stringify(r)))
    bot.on('error', (e) => console.log(`[${name}] error:`, e.message))

    bot.on('end', (r) => {
        state.ended = true
        if (state.ws) state.ws.close()

        console.log(`[${name}] disconnected (${r}), retry in ${retryMs / 1000}s`)
        setTimeout(() => startBot(i, Math.min(retryMs * 2, 60000)), retryMs)
    })
}

for (let i = 0; i < COUNT; i++) {
    setTimeout(() => startBot(i), i * 1000)
}