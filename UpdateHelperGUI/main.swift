import Cocoa

// 显式设置应用 delegate 并启动应用
let app = NSApplication.shared
let delegate = UpdateHelperGUIApp()
app.delegate = delegate
app.run()



