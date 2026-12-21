class_name PlayerCharacter
extends RefCounted
## Who the player controls, and who walks beside them. Oliver is playable and Amelia is his companion (see
## docs/DESIGN_DELTA.md). Rooms read these constants instead of naming a character, so the choice lives in one place.

const ID := "oliver_bennett"
const NAME := "Oliver"
## Oliver's walk sheets. His art is drawn smaller than Amelia's, so SIZE makes him 1.10 times Amelia's height.
const ANIMATIONS := "res://data/oliver_animations.json"
const SIZE := 1.30

const COMPANION_ID := "amelia_bennett"
const COMPANION_NAME := "Amelia"
const COMPANION_ANIMATIONS := "res://data/character_animations.json"
const COMPANION_SIZE := 1.0
