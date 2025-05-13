//
//  main.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/14.
//

import Foundation
import Cocoa


let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate

_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
