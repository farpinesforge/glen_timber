# Product decisions

The owner's answers to the questions that shape the game. Agents read the
relevant parts of this via their prompts; update it when your mind changes.

Last updated: 2026-09-24

## Settled

| Question | Answer |
|---|---|
| Genre | 2D top-down action-adventure |
| Inspirations | Goblin Sword, classic Zelda; SNES-era pixel art |
| First prototype | One room, a player who walks, a sword swing, one enemy that fights back |
| Primary platform | **iOS phones.** Desktop is for testing convenience |
| Art direction | Placeholder shapes and flat colours for now |
| Engine | Godot 4.7, GDScript |

## Open

**Combat system.** Deliberately undecided. Build the prototype, play it on a
phone, then choose. The action-adventure slice doesn't commit us: it works with
real-time melee, and the codebase stays small enough to pivot toward
turn-based if the phone controls feel bad.

**Scope.** Unknown until the first prototype is playable. Don't plan past the
first milestone.

**Art sourcing.** When placeholders stop being good enough: free CC0 packs
(Kenney, LPC) or commissioned work. Not yet a real question.

## Consequences worth remembering

**Mobile-first drives the input abstraction.** Gameplay reads `InputSource`,
never `Input`. A virtual joystick and a keyboard feed the same code path. This
is enforced in the Programmer and Programming Lead prompts because retrofitting
it later would touch every gameplay script.

**Mobile-first drives the screen setup.** 640x360 base viewport with
`canvas_items` stretch and `expand` aspect: pixel art scales cleanly, and
phones with unusual aspect ratios show slightly more of the scene rather than
letterboxing.

Orientation is `4` (`SCREEN_SENSOR_LANDSCAPE`) — landscape, with the phone
holdable either way up. The first version of this file set portrait (`1`)
against a 16:9 landscape viewport, which would have letterboxed badly on a
phone. A top-down game driven by a thumb joystick wants the wide axis.

**Renderer is `mobile`, not `gl_compatibility`.** The Mobile renderer uses
Vulkan through MoltenVK on macOS and Metal on iOS, which is Godot's
recommended path for iOS targets. It is also markedly more reliable in the
macOS editor: the original GL Compatibility setting hung the editor on launch
badly enough to need a force-quit. Compatibility would only be worth
revisiting for a web export or very old devices.

**Placeholder art is a hard rule, not a preference.** A `.tscn` that references
a texture file which doesn't exist fails the headless boot check, which blocks
QA. Agents are told to use `ColorRect` and never to invent asset paths.
