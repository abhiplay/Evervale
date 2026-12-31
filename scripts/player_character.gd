class_name PlayerCharacter
extends RefCounted
## Who the player controls, and who walks beside them. Oliver is playable and Amelia is his companion (see
## docs/DESIGN_DELTA.md). Rooms read these constants instead of naming a character, so the choice lives in one place.

const ID := "oliver_bennett"
const NAME := "Oliver"
## Oliver's walk sheets. His art is drawn smaller than Amelia's, so SIZE makes him 1.10 times Amelia's height.
const ANIMATIONS := "res://data/oliver_animations.json"
const SIZE := 1.30

## Oliver's height on a 960 x 540 screen, the same in every scene; everyone else is sized from it.
const SCREEN_HEIGHT := 88.0
## His height in a picture is his scene's PLAYER_SCALE times this.
const HEIGHT := 648.75
## The PLAYER_SCALE of a scene painted close up: as large as the whole picture on screen allows.
const WHOLE_PICTURE := 1.0


## The PLAYER_SCALE that makes him this tall in a picture, in picture pixels.
static func scale_for(picture_height: float) -> float:
	return picture_height / HEIGHT


## A scene's PLAYER_SCALE, held to the size at which the whole picture on screen shows him at SCREEN_HEIGHT.
static func scale_in(picture: Vector2, wanted: float) -> float:
	return minf(wanted, SCREEN_HEIGHT / HEIGHT / FitCamera.fit_scale(picture, Vector2(960, 540)))


## How much closer than the whole picture the view must be for him to be SCREEN_HEIGHT tall.
static func closeness(picture: Vector2, scale: float) -> float:
	return SCREEN_HEIGHT / HEIGHT / scale / FitCamera.fit_scale(picture, Vector2(960, 540))


## The way he faces when he comes into a place at a point: away from the nearest of the ways out (rectangles), so into the place and
## not at the viewer. In a corner of the picture he faces out of the corner, as the paths there run.
static func facing_in(point: Vector2, ways: Array, picture: Vector2) -> Vector2:
	var middle := picture / 2.0 - point
	if absf(middle.x) > picture.x * 0.3 and absf(middle.y) > picture.y * 0.3:
		return middle.sign()
	var inward := middle
	var nearest := INF
	for way: Rect2 in ways:
		var from := point.clamp(way.position, way.end)
		var gap := from.distance_to(point)
		if gap < nearest:
			nearest = gap
			inward = point - from if gap > 1.0 else middle
	return Vector2(signf(inward.x), 0) if absf(inward.x) > absf(inward.y) else Vector2(0, signf(inward.y))

const COMPANION_ID := "amelia_bennett"
const COMPANION_NAME := "Amelia"
const COMPANION_ANIMATIONS := "res://data/character_animations.json"
const COMPANION_SIZE := 1.0
