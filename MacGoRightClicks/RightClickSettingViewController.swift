import Cocoa

class RightClickSettingViewController: NSViewController {
    
    private var rightClickSettingView: RightClickSettingView {
        return view as! RightClickSettingView
    }
    
    override func loadView() {
        self.view = RightClickSettingView(frame: NSRect(x: 0, y: 0, width: 116, height: 548))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 