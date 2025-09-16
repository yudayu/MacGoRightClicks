//
//  DuplicateFileCleanupContentView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import SwiftUI

// MARK: - Main Content View

struct DuplicateFileCleanupContentView: View {
    let urls: [URL]
    let fileType: DuplicateFileCleanupActionType
    
    @State private var currentStep: DuplicateFileCleanupStep = .scanning
    @State private var duplicateFiles: [String: [URL]] = [:]
    @State private var scanStats: DuplicateFileScanner.DuplicateScanStats = .init()
    @State private var isScanning = false
    @State private var scanProgress: Double = 0.0
    
    var body: some View {
        ZStack {
            // 毛玻璃背景
            VisualEffectView(material: .titlebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
            
            // 根据当前步骤显示不同的视图
            Group {
                switch currentStep {
                case .scanning:
                    ScanningView(
                        progress: scanProgress,
                        isScanning: isScanning,
                        onScanComplete: { result in
                            duplicateFiles = result
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = result.isEmpty ? .noDuplicates : .results
                            }
                        }
                    )
                case .results:
                    DuplicateFileCleanupResultsView(
                        duplicateFiles: duplicateFiles,
                        stats: scanStats,
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        },
                        onCleanup: { cleanedCount in
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .cleanupComplete(cleanedCount)
                            }
                        }
                    )
                case .noDuplicates:
                    NoDuplicatesView(
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        }
                    )
                case .cleanupComplete(let count):
                    CleanupCompleteView(
                        cleanedCount: count,
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        }
                    )
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
        .frame(width: 862, height: 604)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .onAppear {
            startScanning()
        }
    }
    
    private func startScanning() {
        isScanning = true
        scanProgress = 0.0
        
        DispatchQueue.global(qos: .userInitiated).async {
            let resultWithStats = DuplicateFileScanner.scanWithStats(in: urls, fileType: fileType)
            
            DispatchQueue.main.async {
                isScanning = false
                scanProgress = 1.0
                
                // 延迟一点时间让进度条完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        duplicateFiles = resultWithStats.duplicates
                        scanStats = resultWithStats.stats
                        // 即使没有重复文件，也进入结果页，在右侧显示空态
                        currentStep = .results
                    }
                }
            }
        }
    }
    
}

// MARK: - Steps Enum

enum DuplicateFileCleanupStep {
    case scanning
    case results
    case noDuplicates
    case cleanupComplete(Int)
}

// MARK: - Scanning View

struct ScanningView: View {
    let progress: Double
    let isScanning: Bool
    let onScanComplete: ([String: [URL]]) -> Void
    
    @State private var rotationAngle: Double = 0
    
    var body: some View {
        VStack {
            // 标题
            Text("重复文件扫描中...")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 旋转的扫描图片
            Image("dark")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 234, height: 234)
                .rotationEffect(.degrees(rotationAngle))
                .animation(.linear(duration: 2.0).repeatForever(autoreverses: false), value: rotationAngle)
                .onAppear {
                    rotationAngle = 360
                }
                .padding(.top, 144)
            
            Spacer()
        }
    }
}

// MARK: - Results View moved to DuplicateFileCleanupResultsView.swift

// MARK: - No Duplicates View

struct NoDuplicatesView: View {
    let onRescan: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            // 图标
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .padding(.top, 100)
            
            // 标题
            Text("未发现重复文件")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
            
            Text("在指定位置未找到重复的文件")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            Spacer()
            
            // 重新扫描按钮
            Button("重新扫描") {
                onRescan()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Cleanup Complete View

struct CleanupCompleteView: View {
    let cleanedCount: Int
    let onRescan: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            // 图标
            Image(systemName: "trash.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
                .padding(.top, 100)
            
            // 标题
            Text("清理完成")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
            
            Text("成功清理 \(cleanedCount) 个重复文件")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            Spacer()
            
            // 重新扫描按钮
            Button("重新扫描") {
                onRescan()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Duplicate File Row

struct DuplicateFileRow: View {
    let files: [URL]
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            .buttonStyle(PlainButtonStyle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(files.first?.lastPathComponent ?? "未知文件")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Text("\(files.count) 个重复文件")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.primary.opacity(0.05))
        )
    }
}

// MARK: - Button Styles

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

//struct SecondaryButtonStyle: ButtonStyle {
//    func makeBody(configuration: Configuration) -> some View {
//        configuration.label
//            .font(.system(size: 14, weight: .medium))
//            .foregroundColor(.primary)
//            .padding(.horizontal, 24)
//            .padding(.vertical, 12)
//            .background(
//                RoundedRectangle(cornerRadius: 8)
//                    .fill(Color.primary.opacity(0.1))
//            )
//            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
//            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
//    }
//}

// MARK: - Visual Effect View for SwiftUI

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .followsWindowActiveState
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
