import Foundation

class LocalizationManager {
    static let shared = LocalizationManager()
    
    private var currentBundle: Bundle?
    
    func setLanguage(_ language: String) {
        NSLog("尝试设置语言: \(language)")
        
        if language == "" {
            currentBundle = Bundle.main
            return
        }
        
        // 检查是否直接支持完整的语言代码
        if let bundlePath = Bundle.main.path(forResource: language, ofType: "lproj") {
            NSLog("找到完整语言代码的资源包: \(language)")
            currentBundle = Bundle(path: bundlePath)
            return
        }
        
        // 如果不支持完整代码，尝试基础语言代码
        let baseLanguage = language.components(separatedBy: "-").first ?? language
        if let bundlePath = Bundle.main.path(forResource: baseLanguage, ofType: "lproj") {
            NSLog("找到基础语言代码的资源包: \(baseLanguage)")
            currentBundle = Bundle(path: bundlePath)
            return
        }
        
        // 如果都不支持，回退系统缺省
//        if let bundlePath = Bundle.main.path(forResource: "en", ofType: "lproj") {
//            NSLog("使用默认英语资源包")
//            currentBundle = Bundle(path: bundlePath)
//        } else {
//            NSLog("无法找到任何语言资源包")
//        }
        
        currentBundle = Bundle.main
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
