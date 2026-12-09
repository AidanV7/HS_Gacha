
extends Node

const NORMAL_ATTACK = preload("res://audio/sfx/combat/normal_attack.ogg")
const POWERFUL_ATTACK = preload("res://audio/sfx/combat/powerful_attack.ogg")

const SPELL_CAST = preload("res://audio/sfx/combat/spell_cast.mp3")
const ENERGY_ATTACK = preload("res://audio/sfx/combat/energy_attack.mp3")
const EARTH_ATTACK = preload("res://audio/sfx/combat/earth_attack.mp3")
const FIRE_ATTACK = preload("res://audio/sfx/combat/fire_attack.mp3")
const FAST_ATTACK = preload("res://audio/sfx/combat/fast_attack.mp3")
const MONSTER_ATTACK = preload("res://audio/sfx/combat/monster_attack.mp3")
const LARGE_MONSTER_ATTACK = preload("res://audio/sfx/combat/large_moster_attack.mp3")

func play_sound(sound: AudioStream):
    if sound == null:
        return

    var player = AudioStreamPlayer.new()
    player.stream = sound
    player.bus = "SFX"
    add_child(player)
    player.finished.connect(player.queue_free)
    player.play()

func play_normal_attack():
    play_sound(NORMAL_ATTACK)

func play_powerful_attack():
    play_sound(POWERFUL_ATTACK)

func play_spell_cast():
    play_sound(SPELL_CAST)

func play_energy_attack():
    play_sound(ENERGY_ATTACK)

func play_earth_attack():
    play_sound(EARTH_ATTACK)

func play_fire_attack():
    play_sound(FIRE_ATTACK)

func play_fast_attack():
    play_sound(FAST_ATTACK)

func play_monster_attack():
    play_sound(MONSTER_ATTACK)

func play_large_monster_attack():
    play_sound(LARGE_MONSTER_ATTACK)
