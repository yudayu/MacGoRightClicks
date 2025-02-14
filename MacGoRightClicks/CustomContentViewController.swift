import Cocoa

class CustomContentViewController: NSViewController {
    
    private var customContentView: CustomContentView {
        return view as! CustomContentView
    }
    
    // 持有对 MainViewController 的引用
    private var mainViewController: MainViewController {
        let mainView = customContentView.mainViewController
        addChild(mainView)
        return mainView
    }
    
    override func loadView() {
        self.view = CustomContentView(frame: NSRect(x: 0, y: 0, width: 172, height: 548))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        addChild(mainViewController)
    }
    
    deinit {
        // 移除子视图控制器
        children.forEach { $0.removeFromParent() }
    }
} 
