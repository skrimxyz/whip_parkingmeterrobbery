RipGame = {
    id       = 'whip_parkingmeterrobbery.rip',
    item     = 'whip_parkingmeterrobbery_coinbox',
    coinbox  = 'whip_pm_coinbox',
    dict     = 'whip_pm_rip',
    tug      = 'tug',
    rip      = 'rip',
    standAt  = vector3(0.3475, 0.8637, 0.995),
    popMs    = 300,
    pocketMs = 1333,
    hand     = { bone = 57005, offset = { 0.0883, -0.0178, -0.0979 }, rot = { 0.0, 11.31, -180.0 } },
}

Whip.skillCheckGame(RipGame.id, {
    label  = 'Rip the coin box',
    desc   = 'Mash the key to fill the ring in time, stage after stage, each harder.',
    levels = { normal = { minMs = 1500, timeoutMs = 120000 } },
    run    = function(_, token) return RipGame.run(token) end,
    cancel = function(token) RipGame.cancel(token) end,
})
