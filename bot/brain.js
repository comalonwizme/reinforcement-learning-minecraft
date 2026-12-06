const WebSocket = require('ws')
const { applyAction } = require('./actions')

const BRAIN_URL = process.env.BRAIN_URL || 'ws://127.0.0.1:8765'
const FRAME_TICKS = 4
const OBS_DIM = 11

function connectBrain (bot, slot, state) {
    if (state.ended) return
    const ws = new WebSocket(BRAIN_URL)
    state.ws = ws
    let chain = Promise.resolve()

    ws.on('open', () => {
        ws.send(JSON.stringify({ type: 'hello', slot }))
    })

    ws.on('message', (data) => {
        let msg
        try {
            msg = JSON.parse(data)
        } catch (e) {
            console.log(`[slot ${slot}] bad json:`, String(data))
            return
        }

        chain = chain
            .then(() => handle(bot, state, ws, msg))
            .catch((e) => console.log(`[slot ${slot}] handle error:`, e.message))
    })

    ws.on('close', () => {
        if (state.ended) return
        if (state.ws !== ws) return
        setTimeout(() => connectBrain(bot, slot, state), 1000)
    })

    ws.on('error', () => {})
}

async function handle (bot, state, ws, msg) {
    if (msg.type === 'reset') {
        // пока ничего: reset арены добавим отдельным шагом
    } else if (msg.type === 'act') {
        applyAction(bot, state, msg.action)
        await bot.waitForTicks(FRAME_TICKS)
    } else {
        return
    }

    const reply = {
        type: 'obs',
        seq: msg.seq,
        obs: new Array(OBS_DIM).fill(0),
        info: {}
    }

    if (ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify(reply))
    }
}

module.exports = { connectBrain }