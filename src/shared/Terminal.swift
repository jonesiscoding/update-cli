//
//  Terminal.swift
//  update-cli
//
//  Provides utilities for detecting terminal capabilities, such as color support and terminal type.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-11 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

// Import the correct system module based on the OS
#if os(Linux)
import Glibc
#else
import Darwin
#endif

enum TerminalType: String {
    case dumb = "dumb"
    case xterm = "xterm"
    case file = "file"
    case other = "other"
}

class Terminal {
    static var colors: Int {
        if !Terminal.isNoColor {
            switch Terminal.name {
                case "xterm":
                    return 8
                case "xterm-16color":
                    return 16
                case "xterm-256color":
                    return 256
                default:
                    return 0
            }
        } else {
            return 0
        }
    }
    
    static var isStdOut: Bool {
        // STDOUT_FILENO is file descriptor 1
        return isatty(STDOUT_FILENO) == 1
    }
    
    static var isNoColor: Bool {
        !(ProcessInfo.processInfo.environment["NO_COLOR"]?.isEmpty ?? true)
    }
    
    static var name: String {
        return ProcessInfo.processInfo.environment["TERM"]?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) ?? "dumb"
    }
        
    static var type: TerminalType {
        let term = Terminal.name
        if term.isEmpty || ["dumb", "cons25", "emacs"].contains(term) {
            return .dumb
        } else if term.contains("xterm") {
            return .xterm
        } else {
            return .other
        }
    }
}
