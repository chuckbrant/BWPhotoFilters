import SwiftUI

struct EditView: View {
    @ObservedObject var model: EditModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            GeometryReader { geo in
                ZStack {
                    if let preview = model.previewImage {
                        let imageFrame = Self.aspectFitFrame(imageSize: preview.size, in: geo.size)
                        Image(uiImage: preview)
                            .resizable()
                            .frame(width: imageFrame.width, height: imageFrame.height)
                            .position(x: imageFrame.midX, y: imageFrame.midY)

                        if model.mode == .crop {
                            CropOverlay(model: model, imageFrame: imageFrame)
                        }
                    } else {
                        ProgressView()
                            .tint(.white)
                            .frame(width: geo.size.width, height: geo.size.height)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .coordinateSpace(name: "cropArea")
            }
            .padding(.top, 60)
            .padding(.bottom, 118)

            VStack {
                modePicker
                    .padding(.top, 12)
                Spacer()
                bottomBar
                    .padding(.bottom, 16)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.mode)
    }

    private var modePicker: some View {
        Picker("Mode", selection: $model.mode) {
            ForEach(EditMode.allCases, id: \.self) { mode in
                Text(mode.rawValue).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .frame(width: 640)
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    @ViewBuilder
    private var bottomBar: some View {
        switch model.mode {
        case .filters:
            filterPicker
        case .filmSim:
            filmSimPicker
        case .fujiSim:
            fujiSimPicker
        case .psPreset:
            psPresetPicker
        case .jpPreset:
            jpPresetPicker
        case .crop:
            ratioPicker
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(PhotoFilter.allCases, id: \.self) { filter in
                        Button {
                            model.selectedFilter = filter
                        } label: {
                            swatch(for: filter)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .frame(maxWidth: 640)
            .background(.ultraThinMaterial, in: Capsule())
            .clipShape(Capsule())
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private func swatch(for filter: PhotoFilter) -> some View {
        let active = model.selectedFilter == filter
        VStack(spacing: 6) {
            Group {
                if filter == .color {
                    Circle()
                        .fill(
                            AngularGradient(
                                colors: [.red, .yellow, .green, .blue, .purple, .red],
                                center: .center
                            )
                        )
                } else {
                    Circle().fill(filter.uiColor)
                }
            }
            .frame(width: active ? 48 : 38, height: active ? 48 : 38)
            .overlay(
                Circle().strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
            )
            .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(filter.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFilter)
    }

    private var filmSimPicker: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(FilmSimulation.allCases, id: \.self) { simulation in
                        Button {
                            model.selectedFilmSim = simulation
                        } label: {
                            filmSwatch(for: simulation)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .frame(maxWidth: 640)
            .background(.ultraThinMaterial, in: Capsule())
            .clipShape(Capsule())
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFilmSim)
    }

    @ViewBuilder
    private func filmSwatch(for simulation: FilmSimulation) -> some View {
        let active = model.selectedFilmSim == simulation
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: simulation.swatchColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: active ? 48 : 38, height: active ? 48 : 38)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(simulation.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 80)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFilmSim)
    }

    private var psPresetPicker: some View {
        VStack(spacing: 10) {
            if model.selectedPSPreset != .none {
                psAmountSlider
            }

            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(PSPreset.allCases, id: \.self) { preset in
                            Button {
                                model.selectedPSPreset = preset
                            } label: {
                                psSwatch(for: preset)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                }
                .frame(maxWidth: 640)
                .background(.ultraThinMaterial, in: Capsule())
                .clipShape(Capsule())
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedPSPreset)
    }

    private var psAmountSlider: some View {
        HStack(spacing: 10) {
            Text("Amount")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Slider(value: $model.psPresetAmount, in: 0...1)
                .tint(.white)
            Text("\(Int((model.psPresetAmount * 100).rounded()))%")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, alignment: .trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    @ViewBuilder
    private func psSwatch(for preset: PSPreset) -> some View {
        let active = model.selectedPSPreset == preset
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: preset.swatchColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: active ? 48 : 38, height: active ? 48 : 38)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(preset.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 80)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedPSPreset)
    }

    private var jpPresetPicker: some View {
        VStack(spacing: 10) {
            if model.selectedJPPreset != .none {
                jpAmountSlider
            }

            // 11 items (10 presets + Original) don't fit in one non-scrolling
            // row even on the smallest supported iPad, so this pill scrolls
            // internally while staying a reasonably-sized, centered capsule.
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(JPPreset.allCases, id: \.self) { preset in
                            Button {
                                model.selectedJPPreset = preset
                            } label: {
                                jpSwatch(for: preset)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                }
                .frame(maxWidth: 640)
                .background(.ultraThinMaterial, in: Capsule())
                .clipShape(Capsule())
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedJPPreset)
    }

    private var jpAmountSlider: some View {
        HStack(spacing: 10) {
            Text("Amount")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Slider(value: $model.jpPresetAmount, in: 0...1)
                .tint(.white)
            Text("\(Int((model.jpPresetAmount * 100).rounded()))%")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, alignment: .trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    @ViewBuilder
    private func jpSwatch(for preset: JPPreset) -> some View {
        let active = model.selectedJPPreset == preset
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: preset.swatchColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: active ? 48 : 38, height: active ? 48 : 38)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(preset.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 80)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedJPPreset)
    }

    private var fujiSimPicker: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(FujifilmSimulation.allCases, id: \.self) { simulation in
                        Button {
                            model.selectedFujiSim = simulation
                        } label: {
                            fujiSwatch(for: simulation)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .frame(maxWidth: 640)
            .background(.ultraThinMaterial, in: Capsule())
            .clipShape(Capsule())
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFujiSim)
    }

    @ViewBuilder
    private func fujiSwatch(for simulation: FujifilmSimulation) -> some View {
        let active = model.selectedFujiSim == simulation
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: simulation.swatchColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: active ? 48 : 38, height: active ? 48 : 38)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(simulation.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 80)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFujiSim)
    }

    private var ratioPicker: some View {
        ZStack {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(CropRatio.allCases) { ratio in
                            Button {
                                model.selectedRatio = ratio
                            } label: {
                                let active = model.selectedRatio == ratio
                                let label = (active && model.isRatioFlipped) ? ratio.flippedLabel : ratio.label
                                Text(label)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(active ? .black : .white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(active ? Color.white : Color.white.opacity(0.15)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                }
                .frame(maxWidth: 640)
                .background(.ultraThinMaterial, in: Capsule())
                .clipShape(Capsule())
                Spacer(minLength: 0)
            }

            HStack {
                Button {
                    model.toggleRatioOrientation()
                } label: {
                    Image(systemName: "crop.rotate")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(Color.white.opacity(0.15)))
                }
                .buttonStyle(.plain)
                .opacity(model.selectedRatio.ratio == nil ? 0.3 : 1)
                .disabled(model.selectedRatio.ratio == nil)
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedRatio)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.isRatioFlipped)
    }

    static func aspectFitFrame(imageSize: CGSize, in containerSize: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0,
              containerSize.width > 0, containerSize.height > 0 else { return .zero }
        let scale = min(containerSize.width / imageSize.width, containerSize.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: (containerSize.width - w) / 2, y: (containerSize.height - h) / 2, width: w, height: h)
    }
}

private struct CropOverlay: View {
    @ObservedObject var model: EditModel
    let imageFrame: CGRect

    @State private var moveStartRect: CGRect?
    @State private var anchorPoint: CGPoint?
    @State private var lockedAspect: CGFloat?
    @State private var pinchStartRect: CGRect?

    private var rectInView: CGRect {
        let r = model.cropRect
        return CGRect(
            x: imageFrame.minX + r.minX * imageFrame.width,
            y: imageFrame.minY + r.minY * imageFrame.height,
            width: r.width * imageFrame.width,
            height: r.height * imageFrame.height
        )
    }

    var body: some View {
        ZStack {
            dimOverlay

            Rectangle()
                .strokeBorder(Color.white, lineWidth: 2)
                .frame(width: rectInView.width, height: rectInView.height)
                .position(x: rectInView.midX, y: rectInView.midY)
                .contentShape(Rectangle())
                .gesture(moveGesture)
                .gesture(pinchGesture)

            ForEach(Corner.allCases, id: \.self) { corner in
                handle(for: corner)
            }
        }
    }

    private var dimOverlay: some View {
        Canvas { context, size in
            var path = Path(CGRect(origin: .zero, size: size))
            path.addRect(rectInView)
            context.fill(path, with: .color(.black.opacity(0.55)), style: FillStyle(eoFill: true))
        }
        .allowsHitTesting(false)
    }

    private func normalizedPoint(from location: CGPoint) -> CGPoint {
        CGPoint(
            x: (location.x - imageFrame.minX) / imageFrame.width,
            y: (location.y - imageFrame.minY) / imageFrame.height
        )
    }

    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("cropArea"))
            .onChanged { value in
                if moveStartRect == nil { moveStartRect = model.cropRect }
                guard let start = moveStartRect else { return }
                let startTouch = normalizedPoint(from: value.startLocation)
                let currentTouch = normalizedPoint(from: value.location)
                let dx = currentTouch.x - startTouch.x
                let dy = currentTouch.y - startTouch.y
                model.setCropRect(
                    center: CGPoint(x: start.midX + dx, y: start.midY + dy),
                    size: start.size
                )
            }
            .onEnded { _ in moveStartRect = nil }
    }

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                if pinchStartRect == nil { pinchStartRect = model.cropRect }
                guard let start = pinchStartRect else { return }
                let center = CGPoint(x: start.midX, y: start.midY)
                model.setCropRect(
                    center: center,
                    size: CGSize(width: start.width * scale, height: start.height * scale)
                )
            }
            .onEnded { _ in pinchStartRect = nil }
    }

    private func handle(for corner: Corner) -> some View {
        let point = corner.point(in: rectInView)
        return Circle()
            .fill(Color.white)
            .frame(width: 22, height: 22)
            .shadow(color: .black.opacity(0.5), radius: 2)
            // Enlarge the tappable area beyond the visible dot (Apple HIG minimum
            // target is 44pt) and give it priority so it can't lose the touch to
            // the move-gesture on the rectangle beneath it, which shares this point.
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .position(point)
            .highPriorityGesture(resizeGesture(for: corner))
    }

    private func resizeGesture(for corner: Corner) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("cropArea"))
            .onChanged { value in
                if anchorPoint == nil {
                    let start = model.cropRect
                    anchorPoint = corner.opposite.point(in: start)
                    lockedAspect = start.height > 0 ? start.width / start.height : nil
                }
                guard let anchor = anchorPoint else { return }
                let rawTouch = normalizedPoint(from: value.location)
                let touch = CGPoint(x: min(max(rawTouch.x, 0), 1), y: min(max(rawTouch.y, 0), 1))

                if model.selectedRatio == .custom {
                    // Free-form: the dragged corner goes wherever you put it.
                    model.setCropRect(anchor: anchor, drag: touch)
                } else if let aspect = lockedAspect, aspect > 0 {
                    // Locked ratio: resize from the anchored corner, clamped so the
                    // opposite corner never overshoots the image edges.
                    let dx = touch.x - anchor.x
                    let dy = touch.y - anchor.y
                    let signX: CGFloat = dx >= 0 ? 1 : -1
                    let signY: CGFloat = dy >= 0 ? 1 : -1
                    let maxWidthFromX = signX >= 0 ? (1 - anchor.x) : anchor.x
                    let maxWidthFromY = (signY >= 0 ? (1 - anchor.y) : anchor.y) * aspect
                    let requestedWidth = max(abs(dx), abs(dy) * aspect)
                    let width = min(requestedWidth, maxWidthFromX, maxWidthFromY)
                    let height = width / aspect
                    let target = CGPoint(x: anchor.x + signX * width, y: anchor.y + signY * height)
                    model.setCropRect(anchor: anchor, drag: target)
                }
            }
            .onEnded { _ in
                anchorPoint = nil
                lockedAspect = nil
            }
    }
}

private enum Corner: CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    var opposite: Corner {
        switch self {
        case .topLeft:     return .bottomRight
        case .topRight:    return .bottomLeft
        case .bottomLeft:  return .topRight
        case .bottomRight: return .topLeft
        }
    }

    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeft:     return CGPoint(x: rect.minX, y: rect.minY)
        case .topRight:    return CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeft:  return CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }
}
