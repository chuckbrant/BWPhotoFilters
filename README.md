# Crop & Filter (iPadPhotoFilters)

An iOS app for cropping and color-grading photos with a stack of five independent filter/preset categories, modeled on real film stocks, digital film simulations, and Lightroom/ACR presets. Every category applies on top of the others, so a shot can be a Portra 400 film sim, a Fujifilm Classic Chrome sim, a Lightroom look, and a red B&W filter all at once.

![Film Sims tab, applying Portra 400 to a photo](screenshots/film-sims.jpg)

## What it does

- **Choose a photo** from the library via `PhotosPicker`, or **share a photo in** from Photos (or any app's share sheet) directly into the editor via the bundled Share Extension.
- **Crop** with a draggable, corner-resizable overlay — freeform, or locked to a preset aspect ratio (3:2, 4:3, 1:1, 4:5, 5:7, 16:9, 65:24), with a one-tap button to flip the locked ratio between portrait and landscape.
- **Stack five filter/preset categories** on the same photo, each with its own picker tab:
  - **B&W Filters** — colored-lens-style contrast filters for black & white: Color, B&W, Yellow, Orange, Red, Green.
  - **Film Sims** — color grades approximating real film stocks: Portra 400, Ektar 100, Gold 200, Superia 400, Vision3 500T.
  - **Fujifilm Sims** — color grades approximating Fujifilm's built-in digital film simulations (the profiles baked into X-Trans/GFX cameras): Provia, Velvia, Astia, Classic Chrome, Reala Ace, Pro Neg. Hi, Pro Neg. Std, Classic Neg, Nostalgic Neg.
  - **PS Presets** — emulated Lightroom/ACR "Look" presets, transcribed from real `.xmp` files: 1C2M, Bluer Hues, Classy, Faded, Greens, Summer Vibes, Everything, Liverbuilding, Wedding, Wedding Boost, Landscapes. Has an Amount slider (0–100%) to blend the look in.
  - **JP Presets** — the 10-preset "JP Presets" Lightroom pack: Washed Green, Punch, Light & Dreamy, Muted, Bright Whites, Washed Orange, Dark & Moody, High Key, Neutral, Heavy Contrast. Also has an Amount slider.
- **Live preview** — every adjustment re-renders a downsampled preview instantly; the full-resolution image is only rendered once, on save.
- **Save** the cropped, graded result back to the photo library as a new asset.

## Filters, by section

### B&W Filters (`PhotoFilter.swift`)
Color, B&W, Yellow, Orange, Red, Green — modeled on the classic contrast filters used in black & white film photography (yellow/orange/red/green filters darken skies and boost contrast by differing amounts). Built from a `CIColorMatrix` (per-filter RGB-to-gray weights) followed by a `CIColorControls` contrast/brightness pass, so each filter has a distinct look even on an already-grayscale source, echoing how colored lens filters shift tonal contrast on real B&W film.

### Film Sims (`FilmSimulation.swift`)
Original, Portra 400, Ektar 100, Gold 200, Superia 400, Vision3 500T — color-grade recipes approximating well-known film stocks. Each is a `Grade` (temperature/tint shift, vibrance, saturation, contrast, brightness, shadow/highlight rolloff, vignette amount) run through a chain of standard Core Image adjustment filters: `CITemperatureAndTint` for the stock's characteristic white-balance cast, `CIVibrance` for a skin-tone-safe saturation lift, `CIColorControls` for overall saturation/contrast/brightness, `CIHighlightShadowAdjust` for tonal rolloff, and `CIVignette` for the edge falloff many of these stocks show.

### Fujifilm Sims (`FujifilmSimulation.swift`)
Original, Provia, Velvia, Astia, Classic Chrome, Reala Ace, Pro Neg. Hi, Pro Neg. Std, Classic Neg, Nostalgic Neg — the same `Grade` recipe and Core Image chain as Film Sims, tuned to approximate Fujifilm's built-in digital film simulations (the profiles baked into X-Trans/GFX cameras).

### PS Presets (`PSPreset.swift`)
Original, 1C2M, Bluer Hues, Classy, Faded, Greens, Summer Vibes, Everything, Liverbuilding, Wedding, Wedding Boost, Landscapes — emulates saved Lightroom/ACR "Look" presets. Each preset is a `LightroomGrade` (Basic panel tone/color values, per-channel RGB tone curves, camera-calibration primaries, split-toning, and the 8 HSL hue-band adjustments Adobe's HSL panel exposes) built by transcribing the preset's `crs:` attribute values straight out of its `.xmp` file. The grade is evaluated per-pixel and baked into a `CIColorCube` 3D lookup table (32³ grid, built once per preset and cached), so applying it at render time is a single Core Image pass. The Amount slider blends between the original and fully-graded image.

### JP Presets (`JPPreset.swift`)
Original, Washed Green, Punch, Light & Dreamy, Muted, Bright Whites, Washed Orange, Dark & Moody, High Key, Neutral, Heavy Contrast — the 10 presets in Daily Collection's "JP Presets" pack, built the same way as PS Presets (`LightroomGrade` → `LightroomLUT` → `CIColorCube`). All 10 share one underlying look (identical tone curves, camera-calibration primaries, and split-toning); only the Basic panel and a few HSL bands vary between them, so a shared `baseGrade()` holds the common part and each preset starts from it. Also has an Amount slider.

## How the filters were built

Three different techniques, matched to what each filter category is approximating:

1. **B&W Filters** — direct `CIColorMatrix` + `CIColorControls` math, since a colored-lens-filter effect is just a per-channel gray weighting plus a tone shift.
2. **Film Sims / Fujifilm Sims** — a small `Grade` struct (temperature, tint, vibrance, saturation, contrast, brightness, shadow/highlight, vignette) run through a fixed chain of Core Image adjustment filters — the same building blocks Photos' own color tools use — tuned by eye/reference to approximate each stock's characteristic cast and tonal response.
3. **PS Presets / JP Presets** — transcribed directly from real Lightroom/ACR `.xmp` preset files: each `crs:` attribute (tone curve points, HSL hue/saturation/luminance per band, split-toning, camera calibration) becomes a field on `LightroomGrade`. `LightroomLUT` evaluates that per-pixel math across a 32×32×32 grid once per preset, bakes it into a `CIColorCube`, and caches it — so a preset that started as hand-tuned Lightroom sliders ends up running as a single GPU lookup at render time.

## Project structure

```
iPadPhotoFilters/             Main app (SwiftUI)
  ├── iPadPhotoFiltersApp.swift        App entry point
  ├── ContentView.swift              Photo picker + save flow
  ├── EditModel.swift                State, crop math, render pipeline, save
  ├── EditView.swift                 Tabbed picker UI, crop overlay, drag/resize gestures
  ├── PhotoFilter.swift              B&W Filters
  ├── FilmSimulation.swift           Film Sims
  ├── FujifilmSimulation.swift       Fujifilm Sims
  ├── PSPreset.swift                 PS Presets
  ├── JPPreset.swift                 JP Presets
  ├── LightroomGrade.swift           Shared per-pixel grade model (tone curves, HSL, split-toning)
  ├── LightroomLUT.swift             CIColorCube builder/cache for LightroomGrade
  └── CropRatio.swift                Aspect ratio presets
iPadPhotoFiltersShare/         Share Extension — same editor, launched from the system share sheet
project.yml                  XcodeGen project spec
```

## Requirements

- Xcode 15+
- iOS 17.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (project is generated from `project.yml`, not committed as a hand-edited `.xcodeproj`)

## Building

```bash
xcodegen generate
open iPadPhotoFilters.xcodeproj
```

Set your own Development Team in **Signing & Capabilities** for both the `iPadPhotoFilters` and `iPadPhotoFiltersShare` targets before running on a device.

## Tech

SwiftUI · Core Image (`CIColorMatrix`, `CIColorControls`, `CITemperatureAndTint`, `CIVibrance`, `CIHighlightShadowAdjust`, `CIVignette`, `CIColorCube`) · PhotosUI · Share Extension (`NSExtensionPointIdentifier: com.apple.share-services`)

## AI assisted

Claude
