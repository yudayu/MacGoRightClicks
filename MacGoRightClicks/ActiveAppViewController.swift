import Cocoa

class ActiveAppViewController: NSViewController {
    
    private var activeAppView: ActiveAppView {
        return view as! ActiveAppView
    }
    
    override func loadView() {
        self.view = ActiveAppView(frame: NSRect(x: 0, y: 0, width: 463, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
