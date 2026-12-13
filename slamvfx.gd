
extends Node2D

@onready var anim= $AnimatedSprite2D 
@onready var dust= $GPUParticles2D
@onready var sound= $AudioStreamPlayer2D


func _ready():
	anim.play()
	dust.emitting = true

	if sound != null:
		sound.play()

	await anim.animation_finished
	await get_tree().create_timer(dust.lifetime).timeout

	queue_free()
