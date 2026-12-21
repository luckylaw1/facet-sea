# Facet Sea

A faceted, low poly ocean for Godot 4, made to look good from above and from below.

- **Waves** drawn as flat, carved faces, from calm to very rough, with smooth changes between them
- **`height_at()`**: ask from a script how high the water is at any point, so things can float on the waves you see
- **The surface from both sides**: sky colours and sun glint above, a bright window straight up from below
- **A clean waterline** when the camera is half under, then fog that darkens with depth
- **Triangle caustics** (moving light on the seafloor) that you can add to your own floor shaders

Everything is made in code and shaders. There are no textures.

## Needs

Godot 4.7 with the **Forward+** renderer. Tested on 4.7.2, Windows, with an AMD RX 5700 XT. The Mobile and Compatibility renderers are untested.

## Install

1. Copy `addons/facet_sea` into your project's `addons` folder.
2. Open `addons/facet_sea/demo/demo.tscn` and press F6 to look around. You can delete the `demo` folder later.

## Use

1. Add a **FacetSea** node. Its position is the middle of the sea and its resting height.
2. Set **Sun** and **World Environment** to yours, so the water matches your light and sky.
3. Pick a **Sea State**, and open **Settings** to change the look.

### Float something

```gdscript
@export var sea: FacetSea

func _physics_process(_delta: float) -> void:
	global_position.y = sea.height_at(global_position)
```

`demo/demo_buoy.gd` also leans with the waves. For physics bodies, push up in proportion to `sea.depth_of(point)` at a few points.

Placing something in `_process()` instead? Use `sea.height_at(point, sea.waves.visual_time())`, which matches the drawn frame.

### Change the weather

```gdscript
sea.sea_state = FacetSea.SeaState.ROUGH  # eases over a few seconds
```

### Caustics on your floor

Give your floor a ShaderMaterial with `shaders/floor.gdshader`, or add two lines to your own shader:

```glsl
#include "res://addons/facet_sea/shaders/caustics.gdshaderinc"
// in fragment(), with your floor's world position and world normal:
EMISSION += ALBEDO * facet_caustics(world_position, world_normal, TIME);
```

Then add the material to the sea's **Caustic Materials** list, so the sea keeps its caustic settings up to date.

### Save and load

Save `sea.waves.time` and `sea.sea_state`, and set them again to bring back the same sea.

## Good to know

- **The sea stays in one place.** Waves calm down between 170 and 420 m from its middle, so the horizon is still. An endless sea that follows the player is not in this version.
- `height_at()` follows the smooth wave the faces are cut from. The flat faces can sit up to about half a metre from it in a normal sea, and more in a rough one. For small things that must sit exactly on the water you see, use `drawn_height_at()`, which costs a few times more.
- See-through objects (glass, particles) are not drawn through the underwater fog.
- Everything below the water height counts as under water, so a dry cave or a ship's hold will look flooded. Turn off **Underwater Enabled** while the camera is in one.
- Use one FacetSea with **Underwater Enabled** at a time.
- The water copies sky colours from a ProceduralSkyMaterial. With another kind of sky, set the two sky colours in the settings.
- With **Dim Light With Depth** on, the sea lowers the sun's energy, the sky's ambient energy and the fog density while the camera is under water, and puts them back afterwards.

## How it was made

The code was written with AI help (Claude), directed and playtested by Lucky.

## License

MIT, see [LICENSE](LICENSE). You can use it in games you sell.
