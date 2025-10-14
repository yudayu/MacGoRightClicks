//
//  AppTheme.swift
//  MacGoRightClicks
//
//  Centralized app background style toggle between blur and solid color.
//

import SwiftUI

public enum AppTheme {
    public static var bgShapeStyle: AnyShapeStyle {
        #if USE_BLUR_BACKGROUND
        return AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(Color("FrameBackColor"))
        #endif
    }
}

public extension Shape {
    @ViewBuilder func appFill() -> some View {
        self.fill(AppTheme.bgShapeStyle)
    }
}
