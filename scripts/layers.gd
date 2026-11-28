class_name Layers

# Physics layer bits. Names match [layer_names] in project.godot.
const PLAYER = 1          # bird hurtbox
const HAZARD = 2          # hurts the bird: pipe halves, enemies, enemy bullets
const SHOOTABLE = 4       # player bullets hit these: pipe halves, enemies
const PLAYER_BULLET = 8
const PICKUP = 16
const SOLID = 32          # blocks enemy bullets: pipe halves
const ENEMY = 64          # enemies only (reflected bullets ignore pipes)
