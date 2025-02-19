import Cocoa

class PreferencesViewController: NSViewController {
    
    private var preferencesView: PreferencesView {
        return view as! PreferencesView
    }
    
    override func loadView() {
        self.view = PreferencesView(frame: NSRect(x: 0, y: 0, width: 463, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
