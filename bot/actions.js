const ACTIONS = ['noop', 
    'forward', 'jump_forward', 
    'turn_left', 'turn_right', 
    'look_up', 'look_down',
    'attack'
]

const STEP = Math.PI / 12
const PITCH_LIMIT = (80 * Math.PI) / 180

function clamp (val, min, max) {
    return Math.max(min, Math.min(max, val))
}

function applyAction (bot, state, id) {
    if (!Number.isInteger(id) || id < 0 || id >= ACTIONS.length) {
        throw new Error(`bad action id: ${id}`)
    }
    bot.clearControlStates()

    const yaw = bot.entity.yaw
    const pitch = bot.entity.pitch

    switch (ACTIONS[id]) {
        case 'noop':
            break
        case 'forward':
            bot.setControlState('forward', true)
            break
        case 'jump_forward':
            bot.setControlState('forward', true)
            bot.setControlState('jump', true)
            break
        case 'turn_left':
            bot.look(yaw + STEP, pitch, true)
            break
        case 'turn_right':
            bot.look(yaw - STEP, pitch, true)
            break
        case 'look_up':
            bot.look(yaw, clamp(pitch + STEP, -PITCH_LIMIT, PITCH_LIMIT), true)
            break
        case 'look_down':
            bot.look(yaw, clamp(pitch - STEP, -PITCH_LIMIT, PITCH_LIMIT), true)
            break
        case 'attack':
            break
    }
}

module.exports = { ACTIONS, applyAction }