local Translations = {
    error = {
        fingerprints = 'You\'ve left a fingerprint on the glass',
        minimum_police = 'Minimum of %{value} police needed',
        wrong_weapon = 'Your weapon is not strong enough..',
        to_much = 'You have to much in your pocket',
        in_use = 'Someone is already smashing this one',
    },
    success = {},
    info = {
        progressbar = 'Smashing the display case',
        palert = 'Vangelico robbery in progress',
    },
    progress = {
        cancel_hint = 'X to cancel',
    },
    general = {
        target_label = 'Smash the display case',
        drawtextui_grab = '[E] Smash the display case',
        drawtextui_broken = 'Display case is broken',
    },
}

Lang = Lang or Locale:new({
    phrases = Translations,
    warnOnMissing = true,
})
