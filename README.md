# Crop & Filter (BWPhotoFilters)

An iOS Photo Editing Extension that adds black & white film-style color filters and freeform/ratio cropping directly inside the Photos app's Edit flow.

## What it does

Open a photo in the Photos app, tap **Edit**, then choose **Crop & Filter** from the extensions row. From there you can:

- **Apply a color filter** — Color, B&W, Yellow, Orange, Red, or Green — modeled on the classic contrast filters used in black & white film photography (yellow/orange/red/green filters darken skies and boost contrast by differing amounts).
- **Crop** with a draggable, corner-resizable overlay, either freeform or locked to a preset aspect ratio (3:2, 4:3, 1:1, 4:5, 5:7, 16:9, 65:24).

The host app itself is just a landing screen explaining how to enable and use the extension — all the editing happens inside the Photos extension UI.

## Project structure

```
BWPhotoFilters/            Host app (SwiftUI) — instructional screen only
BWPhotoFiltersExt/         Photo Editing Extension — the actual editor
  ├── PhotoEditingViewController.swift   PHEditingExtensionContext entry point
  ├── EditView.swift                     Crop + filter UI, drag/resize gestures
  ├── PhotoFilter.swift                  Color-matrix filter definitions + CoreImage renderer
  └── CropRatio.swift                    Aspect ratio presets
project.yml                 XcodeGen project spec
```

## Requirements

- Xcode 15+
- iOS 17.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (project is generated from `project.yml`, not committed as a hand-edited `.xcodeproj`)

## Building

```bash
xcodegen generate
open BWPhotoFilters.xcodeproj
```

Set your own Development Team in **Signing & Capabilities** for both the `BWPhotoFilters` and `BWPhotoFiltersExt` targets before running on a device.

## How the filters work

Each filter defines RGB-to-gray weights (`CIColorMatrix`) plus a contrast/brightness pass (`CIColorControls`), so the effect mimics how colored lens filters shift tonal contrast on black & white film rather than just desaturating the image.

## Tech

SwiftUI · Core Image · PhotosUI Editing Extension (`PHEditingExtensionContext`)

## AI assisted

Claude
