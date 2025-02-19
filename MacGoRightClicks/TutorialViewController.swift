import Cocoa

class TutorialViewController: NSViewController {
    
    private var tutorialView: TutorialView {
        return view as! TutorialView
    }
    
    override func loadView() {
        self.view = TutorialView(frame: NSRect(x: 0, y: 0, width: 463, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
