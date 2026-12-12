# Camera rigs

d3d does not replace Defold's camera component. The component still owns the
view and projection matrices; the rigs are scripts that move and rotate the
game object the component is attached to. That keeps `camera.get_view()` and
`render.set_camera()` behaviour intact and means a rig can be swapped without
touching the render script.

Four rigs ship in `d3d/camera/`:

| Script | Use |
| --- | --- |
| `camera_orbit.script` | Turntables, model viewers, strategy cameras |
| `camera_fp.script` | Walking first-person cameras |
| `camera_follow.script` | Damped third-person follow cameras |
| `camera_photo.script` | Free-fly screenshot/debug cameras |

## Quick start with a prefab

The fastest path is one of the prepared game objects in `d3d/prefabs/`:
`camera_orbit.go`, `camera_fp.go` and `camera_photo.go`. Each prefab contains a
built-in camera component with id `camera` and the matching rig script.

1. Add d3d to the project's dependencies.
2. Drag `d3d/prefabs/camera_orbit.go` into a collection and give the instance
   the id `camera`.
3. Point the renderer at the camera component in `game.project`:

   ```ini
   [d3d]
   camera = main:/camera#camera
   ```

4. Make sure the required input actions exist (see below).
5. Build and run.

The example project uses exactly this setup. Its collection instantiates
`/d3d/prefabs/camera_orbit.go` and overrides `target`, `auto_orbit_speed`,
`pitch` and `distance` through `component_properties`.

For an unattended turntable, set `auto_orbit_speed` to a non-zero value and
`acquire_input_focus` to `false`. The example keeps input focus enabled so drag
rotation still works, and uses six degrees per second.

## Input bindings

The built-in `builtins/input/all.input_bindingc` maps every key and mouse button
to actions named after the input, so the example works with no extra setup. A
real project should bind only the actions it needs. The rigs use these action
names:

| Action | Used by | Default binding |
| --- | --- | --- |
| `key_w`, `key_s`, `key_a`, `key_d` | first-person, photo | WASD |
| `key_q`, `key_e` | first-person, photo | down / up |
| `key_lshift` | first-person, photo | sprint / boost |
| `mouse_button_left` | orbit, first-person | rotate / look |
| `mouse_button_right` | photo | look |
| `mouse_wheel_up`, `mouse_wheel_down` | orbit, photo | zoom / speed |

The action names are the contract, not the physical keys. A project can bind
`KEY_UP` to the `key_w` action if it wants arrow-key movement. A minimal binding
file looks like this:

```ini
key_trigger {
  input: KEY_W
  action: "key_w"
}
key_trigger {
  input: KEY_A
  action: "key_a"
}
key_trigger {
  input: KEY_S
  action: "key_s"
}
key_trigger {
  input: KEY_D
  action: "key_d"
}
key_trigger {
  input: KEY_Q
  action: "key_q"
}
key_trigger {
  input: KEY_E
  action: "key_e"
}
key_trigger {
  input: KEY_LSHIFT
  action: "key_lshift"
}
mouse_trigger {
  input: MOUSE_BUTTON_LEFT
  action: "mouse_button_left"
}
mouse_trigger {
  input: MOUSE_BUTTON_RIGHT
  action: "mouse_button_right"
}
mouse_trigger {
  input: MOUSE_WHEEL_UP
  action: "mouse_wheel_up"
}
mouse_trigger {
  input: MOUSE_WHEEL_DOWN
  action: "mouse_wheel_down"
}
```

A mouse trigger must exist for the engine to deliver pointer movement
(`action.dx`/`action.dy`), even when the rig does not use the button itself.

## Orbit camera

`camera_orbit.script` orbits a world-space target. Yaw `0` places the camera on
the target's +Z side; negative pitch moves the camera above the target and
looks down.

| Property | Default | Meaning |
| --- | --- | --- |
| `target` | `(0, 0, 0)` | World-space orbit point |
| `distance` | `7.0` | Distance from the target |
| `yaw` | `0.0` | Initial yaw in degrees |
| `pitch` | `-12.0` | Initial pitch in degrees |
| `min_distance` | `1.5` | Zoom-in clamp |
| `max_distance` | `40.0` | Zoom-out clamp |
| `min_pitch` | `-89.0` | Pitch clamp |
| `max_pitch` | `89.0` | Pitch clamp |
| `orbit_speed` | `0.25` | Degrees per pointer pixel |
| `zoom_step` | `0.12` | Fraction of distance per wheel step |
| `auto_orbit_speed` | `0.0` | Degrees per second; `0` disables |
| `rotate_button` | `mouse_button_left` | Button held to drag |
| `acquire_input_focus` | `true` | Acquire pointer input on init |

Dragging rotates the camera around the target so the scene follows the pointer.
Mouse movement is consumed only while the rotate button is held, so a HUD above
the camera can still receive clicks.

The rig does not ray-cast against geometry. A camera boom that should not clip
through walls needs a collision-aware variant.

## First-person camera

`camera_fp.script` moves on the horizontal plane, uses `Q`/`E` for vertical
movement and keeps walk speed independent of pitch. Drag with the look button to
rotate.

| Property | Default | Meaning |
| --- | --- | --- |
| `move_speed` | `4.5` | Metres per second |
| `sprint_multiplier` | `2.5` | Speed multiplier while sprinting |
| `look_sensitivity` | `0.15` | Degrees per pointer pixel |
| `invert_y` | `false` | Invert vertical look |
| `min_pitch` | `-89.0` | Pitch clamp |
| `max_pitch` | `89.0` | Pitch clamp |
| `look_button` | `mouse_button_left` | Button held to look |
| `acquire_input_focus` | `true` | Acquire input on init |

The initial yaw and pitch come from the game object's rotation, so a prefab
instance placed with a rotation starts looking in that direction.

Defold 1.14 has no built-in pointer lock. The rig deliberately uses drag-to-look
instead of hiding or locking the cursor. A game that already ships a
pointer-lock extension can keep using it and drive the rig's yaw/pitch, or
replace the `on_input` handler with the extension's deltas.

## Follow camera

`camera_follow.script` is not shipped as a prefab because it needs a target. Add
the script next to a camera component and set `target` to the game object or
component to follow.

| Property | Default | Meaning |
| --- | --- | --- |
| `target` | current component | URL to follow; required |
| `distance` | `6.0` | Offset along the target's back axis |
| `height` | `2.5` | Offset above the target |
| `look_height` | `1.0` | Point above the target origin to look at |
| `position_damping` | `6.0` | Position smoothing rate |
| `rotation_damping` | `8.0` | Rotation smoothing rate |
| `look_ahead` | `0.15` | Seconds of target velocity to lead by |
| `use_target_rotation` | `true` | Rotate the offset with the target's yaw |
| `acquire_input_focus` | `false` | Input is not needed by this rig |

Without a target the rig prints a warning and disables itself instead of
falling back to an arbitrary game object. The camera does not test collisions;
ray-cast a boom in front of the offset for a production third-person camera.

## Photo camera

`camera_photo.script` is a free-fly camera for captures and debug tours. It
smooths velocity, uses the mouse wheel to change the base speed and right-drag
to look.

| Property | Default | Meaning |
| --- | --- | --- |
| `move_speed` | `6.0` | Base metres per second |
| `boost_multiplier` | `3.0` | Multiplier while Shift is held |
| `acceleration` | `10.0` | Velocity smoothing rate |
| `look_sensitivity` | `0.12` | Degrees per pointer pixel |
| `invert_y` | `false` | Invert vertical look |
| `min_speed` | `0.5` | Wheel-speed clamp |
| `max_speed` | `50.0` | Wheel-speed clamp |
| `speed_step` | `1.25` | Multiplier per wheel step |
| `min_pitch` | `-89.0` | Pitch clamp |
| `max_pitch` | `89.0` | Pitch clamp |
| `look_button` | `mouse_button_right` | Button held to look |
| `acquire_input_focus` | `true` | Acquire input on init |

## Several cameras

Only the camera named by `d3d.camera` is used by the render script. Other camera
components can exist in the scene, but they should not run an input-acquiring
rig at the same time: all input listeners on the stack receive the same events.
Disable the inactive rig's component or set `acquire_input_focus = false` and
switch cameras explicitly.

The built-in camera component can be disabled with `msg.post("#camera",
"disable")` and re-enabled with `"enable"`, as with any other component.

## Limitations

- Drag-to-look rather than pointer lock; Defold 1.14 has no cursor-lock API.
- No collision-aware camera boom in the orbit or follow rigs.
- Rigs move the game object directly; they do not use physics or character
  controllers.
- There is no camera shake, FOV kick or photo-mode depth-of-field layer yet.
