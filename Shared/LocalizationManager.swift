import Foundation

class LocalizationManager {
    static let shared = LocalizationManager()
    
    private var currentBundle: Bundle?
    
    func setLanguage(_ language: String) {
        if let bundlePath = Bundle.main.path(forResource: language, ofType: "lproj"),
           let bundle = Bundle(path: bundlePath) {
            currentBundle = bundle
        }
    }
    
    func localizedString(_ key: String, comment: String) -> String {
        if let bundle = currentBundle {
            return NSLocalizedString(key, 
                                   tableName: "Localizable", 
                                   bundle: bundle, 
                                   value: key, 
                                   comment: comment)
        }
        return key
    }
} 
