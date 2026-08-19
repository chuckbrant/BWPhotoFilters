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
        .frame(width: 220)
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    @ViewBuilder
    private var bottomBar: some View {
        switch model.mode {
        case .filters:
            filterPicker
        case .crop:
            ratioPicker
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 14) {
            ForEach(PhotoFilter.allCases, id: \.self) { filter in
                Button {
                    model.selectedFilter = filter
                } label: {
                    swatch(for: filter)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private func swatch(for filter: PhotoFilter) -> some View {
        let active = model.selectedFilter == filter
        VStack(spacing: 4) {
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
            .frame(width: active ? 36 : 28, height: active ? 36 : 28)
            .overlay(
                Circle().strokeBorder(.white.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1)
            )
            .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 1)

            Text(filter.label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : 0.55))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedFilter)
    }

    private var ratioPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CropRatio.allCases) { ratio in
                    Button {
                        model.selectedRatio = ratio
                    } label: {
                        let active = model.selectedRatio == ratio
                        Text(ratio.label)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(active ? .black : .white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(active ? Color.white : Color.white.opacity(0.15)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.selectedRatio)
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
    @State private var resizeStartRect: CGRect?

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

    private func handle(for corner: Corner) -> some View {
        let point = corner.point(in: rectInView)
        return Circle()
            .fill(Color.white)
            .frame(width: 22, height: 22)
            .shadow(color: .black.opacity(0.5), radius: 2)
            .position(point)
            .gesture(resizeGesture(for: corner))
    }

    private func resizeGesture(for corner: Corner) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("cropArea"))
            .onChanged { value in
                if resizeStartRect == nil { resizeStartRect = model.cropRect }
                guard let start = resizeStartRect, start.height > 0 else { return }
                let center = CGPoint(x: start.midX, y: start.midY)
                let aspect = start.width / start.height
                let touch = normalizedPoint(from: value.location)
                let dx = abs(touch.x - center.x)
                let dy = abs(touch.y - center.y)
                let halfW = max(dx, dy * aspect)
                let halfH = halfW / aspect
                model.setCropRect(center: center, size: CGSize(width: halfW * 2, height: halfH * 2))
            }
            .onEnded { _ in resizeStartRect = nil }
    }
}

private enum Corner: CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeft:     return CGPoint(x: rect.minX, y: rect.minY)
        case .topRight:    return CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeft:  return CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }
}
