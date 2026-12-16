Geo = {
    open    = { prop_parknmeter_01 = 'whip_pm_open_01', prop_parknmeter_02 = 'whip_pm_open_02' },
    heads   = { prop_parknmeter_01 = { 0.0 }, prop_parknmeter_02 = { -0.163, 0.163 } },

    hinge   = vector3(-0.058, 0.0515, 0.888),
    lock    = vector3(0.058, 0.0042, 0.017),
    faceY   = 0.0557,
    lockZ   = 0.905,

    pinY      = { -0.0167, -0.0207, -0.0247, -0.0287, -0.0327 },
    keyPins   = { 'whip_pm_kpin_1', 'whip_pm_kpin_2', 'whip_pm_kpin_3', 'whip_pm_kpin_4' },
    keyLen    = { 0.0040, 0.0050, 0.0060, 0.0070 },
    driverLen = 0.0055,
    tipRest   = -0.0010,
    shear     = 0.0072,
    chamberTop = 0.0222,
    springLen = 0.016,
    springSolid = 0.0026,
    tipMax    = 0.0040,

    box      = vector3(0.0, 0.014, 0.841),
    boxSlide = 0.074,
    boxSill  = 0.048,
    boxTilt  = 30.0,

    doorOpen = 105.0,
    plugOpen = 90.0,

    clips = {
        dict = 'whip_pm_meter',
        from = 0.1935,
    },
}
