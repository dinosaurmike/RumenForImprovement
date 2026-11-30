# Blender (.glb) Drop-In Model Slots

Any `.glb` placed in the paths below automatically replaces the procedural 50/50 A+D fallback mesh at runtime.

## Conventions for 3D Artists
- **Scale:** `1.0` Blender unit = `1.0` meter
- **Orientation:** `+Y` Up, `-Z` Forward, origin `(0, 0, 0)` resting flat on the ground plane
- **Style:** 50/50 Tactile Brass & Oak (A) + Skewed Satirical Bio-Lab (D), bright sunlit palette

## Supported Auto-Override Slots

| Slot Path (`res://assets/models/...`) | Expected Named Pivot / Child Nodes |
| :--- | :--- |
| `machines/waterwheel.glb` | `Wheel`, `Wheel2`, `DynamoRotor`, `Needle` |
| `machines/hopper.glb` | `Wheel`, `Needle`, `CudFluid`, `MastAnchor` |
| `props/trough.glb` | `SlopSurface` |
| `props/mailbox.glb` | `Flag` |
| `props/truck_sign.glb` | `ScreenMount` |
