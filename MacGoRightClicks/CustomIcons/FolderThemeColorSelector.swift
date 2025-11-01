//
//  FolderThemeColorSelector.swift
//  MacGoRightClicks
//
//  Extracted custom theme color selector (based on ColorSelectItemView style)
//

import SwiftUI
import AppKit

// MARK: - Generic Themed Slider (matches screenshot style)
struct ThemedSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var accentColor: Color = .accentColor

    private let trackHeight: CGFloat = 4
    private let knobDiameter: CGFloat = 18

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, knobDiameter)
            let progress = CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            let knobX = max(knobDiameter/2, min(width - knobDiameter/2, progress * (width - knobDiameter)))

            ZStack(alignment: .leading) {
                // Full track
                RoundedRectangle(cornerRadius: trackHeight/2)
                    .fill(Color.gray.opacity(0.4))
                    .frame(height: trackHeight)
                // Filled track
                RoundedRectangle(cornerRadius: trackHeight/2)
                    .fill(accentColor)
                    .frame(width: knobX, height: trackHeight)
                // Knob
                Circle()
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.25), radius: 1, x: 0, y: 0)
                    .frame(width: knobDiameter, height: knobDiameter)
                    .position(x: knobX, y: trackHeight/2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let x = max(0, min(value.location.x - knobDiameter/2, width - knobDiameter))
                        let ratio = Double(x / (width - knobDiameter))
                        let raw = range.lowerBound + ratio * (range.upperBound - range.lowerBound)
                        if step > 0 {
                            let steps = round((raw - range.lowerBound) / step)
                            self.value = min(range.upperBound, max(range.lowerBound, range.lowerBound + steps * step))
                        } else {
                            self.value = min(range.upperBound, max(range.lowerBound, raw))
                        }
                    }
            )
        }
        .frame(minWidth: 120, maxWidth: .infinity, minHeight: 18, maxHeight: 18)
    }
}

struct FolderThemeColorSelector: View {
    @Binding var themeColor: Color
    @State private var showingColorPicker = false
    @State private var showingCustomPanel = false
    @State private var isHovered = false
    @State private var colorOpacity: Double = 1.0
    @State private var selectedColor: Color = .blue
    @State private var initialThemeColor: Color?

    private let presetColors: [Color] = [
        Color(hex:"56C1FF"), Color(hex:"72FDEA"), Color(hex:"88FA4F"), Color(hex:"FFF056"), Color(hex:"FF968D"), Color(hex:"FF95CA"),
        Color(hex:"00A1FF"), Color(hex:"15E6CF"), Color(hex:"60D937"), Color(hex:"FFDA31"), Color(hex:"FF644E"), Color(hex:"FF42A1"),
        Color(hex:"0076BA"), Color(hex:"00AC8E"), Color(hex:"1FB100"), Color(hex:"FEAE00"), Color(hex:"ED220D"), Color(hex:"D31876"),
        Color(hex:"004D80"), Color(hex:"006C65"), Color(hex:"027101"), Color(hex:"F27200"), Color(hex:"B51800"), Color(hex:"970E53"),
        Color(hex:"FFFFFF"), Color(hex:"D5D5D5"), Color(hex:"929292"), Color(hex:"5E5E5E"), Color(hex:"303030"), Color(hex:"000000")
    ]

    var body: some View {
        HStack(spacing: 0) {
            // Left: current color + preset popover
            Button(action: { showingColorPicker.toggle() }) {
                ZStack {
                    Rectangle()
                        .fill(themeColor)
                        .frame(width: 48, height: 22)
                    if isHovered {
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.black.opacity(0.4))
                            .frame(width: 10, height: 10)
                            .padding(.leading, 32)
                            .transition(.opacity)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
            .onHover { isHovered = $0 }
            .popover(
                isPresented: $showingColorPicker,
                attachmentAnchor: .rect(.rect(CGRect(x: 0, y: 4, width: 48, height: 22))),
                arrowEdge: .bottom
            ) {
                FolderColorPickerPopover(
                    selectedColor: Binding(get: { themeColor }, set: { themeColor = $0; selectedColor = $0 }),
                    colorOpacity: $colorOpacity,
                    presetColors: presetColors,
                    onSelect: { _, color in themeColor = color }
                )
                .frame(width: 250, height: 150)
            }

            // Right: custom color panel trigger
            Button(action: { showingCustomPanel.toggle() }) {
                ZStack {
                    Rectangle()
                        .fill(showingCustomPanel ? Color.accentColor : Color.white)
                        .frame(width: 22, height: 22)
                    Rectangle()
                        .fill(Color.black.opacity(0.1))
                        .frame(width: 1, height: 22)
                        .offset(x: -11)
                    Image("colorPanel")
                        .resizable()
                        .frame(width: 16, height: 16)
                }
            }
            .buttonStyle(PlainButtonStyle())
            .popover(
                isPresented: $showingCustomPanel,
                attachmentAnchor: .rect(.rect(CGRect(x: 0, y: 4, width: 22, height: 22))),
                arrowEdge: .bottom
            ) {
                FolderCustomColorPanel(
                    selectedColor: Binding(get: { themeColor }, set: { themeColor = $0 }),
                    alpha: $colorOpacity
                ) { color in
                    themeColor = color
                }
                .frame(width: 251, height: 332)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.primary.opacity(0.3), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .onAppear {
            if initialThemeColor == nil {
                initialThemeColor = themeColor
            }
        }
    }
}

struct FolderColorPickerPopover: View {
    @Binding var selectedColor: Color
    @Binding var colorOpacity: Double
    let presetColors: [Color]
    let onSelect: (Int, Color) -> Void
    @State private var selectedPresetIndex: Int = -1

    var body: some View {
        VStack(spacing: 0) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(37), spacing: 1), count: 6), spacing: 1) {
                ForEach(0..<presetColors.count, id: \.self) { index in
                    Button(action: {
                        selectedPresetIndex = index
                        selectedColor = presetColors[index]
                        onSelect(index, selectedColor)
                    }) {
                        ZStack {
                            Rectangle()
                                .fill(presetColors[index])
                                .frame(width: 37, height: 20)
                            if selectedPresetIndex == index {
                                Rectangle()
                                    .stroke(Color.white, lineWidth: 2)
                                    .frame(width: 35, height: 18)
                            } else {
                                Rectangle()
                                    .stroke(Color.black.opacity(0.2), lineWidth: 1)
                                    .frame(width: 36, height: 19)
                            }
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            Spacer()
        }
        .background(Color.white.opacity(0.60).blur(radius: 200))
        .cornerRadius(12)
        .onAppear { DispatchQueue.main.async { selectedPresetIndex = indexOfMatchingPreset() ?? -1 } }
        .onChange(of: selectedColor) { _ in selectedPresetIndex = indexOfMatchingPreset() ?? -1 }
    }

    private func indexOfMatchingPreset() -> Int? {
        guard let (tr, tg, tb) = rgb255Triplet(from: selectedColor) else { return nil }
        for (idx, c) in presetColors.enumerated() {
            if let (pr, pg, pb) = rgb255Triplet(from: c), pr == tr, pg == tg, pb == tb { return idx }
        }
        return nil
    }
    private func rgb255Triplet(from color: Color) -> (Int, Int, Int)? {
        guard let ns = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ns.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }
}

struct FolderCustomColorPanel: View {
    @Binding var selectedColor: Color
    @Binding var alpha: Double
    var onChange: (Color) -> Void

    @State private var hue: Double = 0.0
    @State private var saturation: Double = 1.0
    @State private var brightness: Double = 1.0
    @State private var hexText: String = ""
    @State private var alphaPercentText: String = ""
    @FocusState private var hexFieldFocused: Bool
    @FocusState private var alphaFieldFocused: Bool

    private var currentOpaqueColor: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
    private var currentColorWithAlpha: Color { currentOpaqueColor.opacity(alpha) }

    var body: some View {
        VStack(spacing: 12) {
            FolderSaturationBrightnessSquare(hue: hue, saturation: $saturation, brightness: $brightness) { _ in applyChange() }
                .frame(width: 227, height: 227)
            FolderHueSlider(hue: $hue) { applyChange() }
                .frame(width: 227, height: 12)
            FolderOpacitySlider(color: currentOpaqueColor, alpha: $alpha) { applyChange() }
                .frame(width: 227, height: 12)
            HStack(spacing: 8) {
                TextField("FFFFFF", text: Binding(
                    get: { hexText },
                    set: { newValue in
                        let filtered = newValue.uppercased().filter { "0123456789ABCDEF".contains($0) }
                        let clipped = String(filtered.prefix(6))
                        hexText = clipped
                        if clipped.count == 6 { applyHexChange(clipped) }
                    }
                ))
                .focused($hexFieldFocused)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.black)
                .padding(.horizontal, 8)
                .frame(width: 91, height: 22)
                .background(Color.white.opacity(0.7))
                .cornerRadius(6)
                ZStack(alignment: .trailing) {
                    TextField("100", text: Binding(
                        get: { alphaPercentText },
                        set: { newValue in
                            let filtered = newValue.filter { $0.isNumber }
                            let clipped = String(filtered.prefix(3))
                            alphaPercentText = clipped
                            applyAlphaPercentChange(clipped)
                        }
                    ))
                    .focused($alphaFieldFocused)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.black)
                    .padding(.leading, 8)
                    .padding(.trailing, 18)
                    .frame(width: 91, height: 22)
                    .background(Color.white.opacity(0.7))
                    .cornerRadius(6)
                    Text("%")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.black.opacity(0.6))
                        .padding(.trailing, 6)
                }
                Button(action: startEyedropper) {
                    Image(systemName: "eyedropper")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.black)
                        .frame(width: 29, height: 22)
                        .background(Color.white.opacity(0.7))
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.60).blur(radius: 200))
        .cornerRadius(12)
        .onAppear {
            if let ns = NSColor(selectedColor).usingColorSpace(.sRGB) {
                var h : CGFloat = 0, s : CGFloat = 0, b : CGFloat = 0, a : CGFloat = 0
                ns.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
                hue = Double(h); saturation = Double(s); brightness = Double(b); alpha = Double(a)
                updateTextFromCurrent()
            }
            DispatchQueue.main.async { hexFieldFocused = false; alphaFieldFocused = false }
        }
    }

    private func applyChange() {
        let newColor = currentOpaqueColor.opacity(alpha)
        selectedColor = newColor
        onChange(newColor)
        updateTextFromCurrent()
    }
    private func updateTextFromCurrent() {
        if let ns = NSColor(currentOpaqueColor).usingColorSpace(.sRGB) {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
            ns.getRed(&r, green: &g, blue: &b, alpha: &a)
            let ri = Int(round(r * 255)), gi = Int(round(g * 255)), bi = Int(round(b * 255))
            hexText = String(format: "%02X%02X%02X", ri, gi, bi)
        }
        let percent = Int(round(alpha * 100)); alphaPercentText = String(percent)
    }
    private func applyHexChange(_ hex6: String) {
        var v: UInt64 = 0; guard Scanner(string: hex6).scanHexInt64(&v) else { return }
        let r = CGFloat((v >> 16) & 0xFF) / 255.0, g = CGFloat((v >> 8) & 0xFF) / 255.0, b = CGFloat(v & 0xFF) / 255.0
        let ns = NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
        var h: CGFloat = 0, s: CGFloat = 0, br: CGFloat = 0, a: CGFloat = 1
        ns.getHue(&h, saturation: &s, brightness: &br, alpha: &a)
        hue = Double(h); saturation = Double(s); brightness = Double(br)
        applyChange()
    }
    private func applyAlphaPercentChange(_ text: String) {
        if text.isEmpty { return }
        let value = min(100, max(0, Int(text) ?? 0)); alpha = Double(value) / 100.0; applyChange()
    }
    private func startEyedropper() {
        let sampler = NSColorSampler()
        sampler.show { nsColor in
            guard let c = nsColor?.usingColorSpace(.sRGB) else { return }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            let ns = NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
            var h: CGFloat = 0, s: CGFloat = 0, br: CGFloat = 0, _a: CGFloat = 1
            ns.getHue(&h, saturation: &s, brightness: &br, alpha: &_a)
            hue = Double(h); saturation = Double(s); brightness = Double(br)
            applyChange()
        }
    }
}

struct FolderSaturationBrightnessSquare: View {
    let hue: Double
    @Binding var saturation: Double
    @Binding var brightness: Double
    var onChanged: (CGPoint) -> Void
    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let knobRadius: CGFloat = 6
            let trackWidth = max(size.width - knobRadius * 2, 1)
            let trackHeight = max(size.height - knobRadius * 2, 1)
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(gradient: Gradient(colors: [.white, Color(hue: hue, saturation: 1, brightness: 1)]), startPoint: .leading, endPoint: .trailing)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(LinearGradient(gradient: Gradient(colors: [.clear, .black]), startPoint: .top, endPoint: .bottom))
                    )
                let indicatorX = knobRadius + CGFloat(saturation) * trackWidth
                let indicatorY = knobRadius + CGFloat(1 - brightness) * trackHeight
                Circle().fill(Color.clear).overlay(Circle().stroke(Color.white, lineWidth: 2)).frame(width: 12, height: 12).position(x: indicatorX, y: indicatorY)
                Circle().fill(Color(hue: hue, saturation: saturation, brightness: brightness)).frame(width: 8, height: 8).position(x: indicatorX, y: indicatorY)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let clampedX = min(max(value.location.x, knobRadius), size.width - knobRadius)
                        let clampedY = min(max(value.location.y, knobRadius), size.height - knobRadius)
                        saturation = trackWidth > 0 ? Double((clampedX - knobRadius) / trackWidth) : 0
                        brightness = trackHeight > 0 ? Double(1 - ((clampedY - knobRadius) / trackHeight)) : 0
                        onChanged(value.location)
                    }
            )
        }
    }
}

struct FolderHueSlider: View {
    @Binding var hue: Double
    var onChanged: () -> Void
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let knobRadius: CGFloat = 8
            let trackWidth = max(width - knobRadius * 2, 1)
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(gradient: Gradient(colors: [Color.red, Color.yellow, Color.green, Color.cyan, Color.blue, Color.purple, Color.red]), startPoint: .leading, endPoint: .trailing))
                let x = knobRadius + CGFloat(hue) * trackWidth
                Circle().fill(Color.clear)
                    .frame(width: 16, height: 16)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .shadow(color: Color.black.opacity(0.30), radius: 4, x: 0, y: 0)
                    .position(x: x, y: geo.size.height/2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let clampedX = min(max(value.location.x, knobRadius), width - knobRadius)
                        let newHue = Double((clampedX - knobRadius) / trackWidth)
                        hue = max(0, min(1, newHue))
                        onChanged()
                    }
            )
        }
    }
}

struct FolderOpacitySlider: View {
    var color: Color
    @Binding var alpha: Double
    var onChanged: () -> Void
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let knobRadius: CGFloat = 8
            let trackWidth = max(width - knobRadius * 2, 1)
            ZStack {
                FolderGridBackgroundView().clipShape(RoundedRectangle(cornerRadius: 6))
                LinearGradient(gradient: Gradient(colors: [color.opacity(0), color]), startPoint: .leading, endPoint: .trailing)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                let x = knobRadius + CGFloat(alpha) * trackWidth
                Circle()
                    .fill(color.opacity(alpha))
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .frame(width: 16, height: 16)
                    .shadow(color: Color.black.opacity(0.30), radius: 4, x: 0, y: 0)
                    .position(x: x, y: height / 2)
            }
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let clampedX = min(max(value.location.x, knobRadius), width - knobRadius)
                        let newAlpha = Double((clampedX - knobRadius) / trackWidth)
                        alpha = max(0, min(1, newAlpha))
                        onChanged()
                    }
            )
        }
    }
}

struct FolderGridBackgroundView: View {
    var body: some View {
        Canvas { context, size in
            let gridSize: CGFloat = 3
            let rows = Int(size.height / gridSize)
            let cols = Int(size.width / gridSize)
            for row in 0...rows {
                for col in 0...cols {
                    let rect = CGRect(x: CGFloat(col) * gridSize, y: CGFloat(row) * gridSize, width: gridSize, height: gridSize)
                    let isEven = (row + col) % 2 == 0
                    let color = isEven ? Color.white : Color.gray.opacity(0.3)
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
    }
}


