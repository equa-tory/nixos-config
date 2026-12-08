-- Springs
hl.curve("s_fast",    { type = "spring", mass = 1, stiffness = 150, dampening = 24.5 })
hl.curve("s_default", { type = "spring", mass = 1, stiffness = 75, dampening = 15 })
hl.curve("s_slow",    { type = "spring", mass = 1, stiffness = 40, dampening = 12.5 })

hl.curve("e_fast",    { type = "spring", mass = 1, stiffness = 950, dampening = 61.5 })
hl.curve("e_default", { type = "spring", mass = 1, stiffness = 400, dampening = 40 })
hl.curve("e_slow",    { type = "spring", mass = 1, stiffness = 200, dampening = 28.5 })

-- Bazier for layers
hl.curve("standart",        { type = "bezier", points = { {0.2, 0.0}, {0.0, 1.0} } })
hl.curve("ephasized_accel", { type = "bezier", points = { {0.3, 0.0}, {0.8, 0.15} } })



-- Animations
hl.animation({ leaf = "windows",       enabled = true,  speed = 5, spring = "s_default" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 5, spring = "s_default", style = "popin 92%"})
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 2, spring = "s_default",       style = "popin 92%" })
hl.animation({ leaf = "windowsMove",   enabled = true,  speed = 5, spring = "s_default" })

hl.animation({ leaf = "layers",        enabled = true,  speed = 3,    bezier = "standart", style = "fade" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 3,    bezier = "standart", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 2.5,  bezier = "ephasized_accel",     style = "fade" }) 

hl.animation({ leaf = "fade",          enabled = true,  speed = 2, spring = "e_default" })        
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 2, spring = "s_default" })    

hl.animation({ leaf = "workspaces",    enabled = true,  speed = 5, spring = "s_default", style = "slide" })
hl.animation({ leaf = "specialWorkspace",    enabled = true,  speed = 3.5, spring = "s_default", style = "slidevert" })
