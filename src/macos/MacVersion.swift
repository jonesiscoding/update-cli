
//
//  MacVersion.swift
//  update-cli
//
//  Factory utilities to generat a SemanticVersion object from a MacOS version source
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

class MacVersion {
    
    // macOS version installed on this device
    static var local: SemanticVersion {
        return SemanticVersion(from: ProcessInfo.processInfo.operatingSystemVersionString)!
    }
    
    static var latest: SemanticVersion? {
        get async {
            return try? await SofaLoader().loadSofa(from: SofaUrl.macOS.url).latest()?.productVersion
        }
    }
    
    // macOS version installed by installer app present in /Applications
    static var installer: SemanticVersion? {
        // Search for Install macOS *.app in /Applications/
        let applicationsPath = "/Applications"
        guard let enumerator = FileManager.default.enumerator(
            at: URL(fileURLWithPath: applicationsPath),
            includingPropertiesForKeys: [.isDirectoryKey]
        ) else {
            return nil
        }
            
        var appPath: String?
        for case let url as URL in enumerator {
            if url.lastPathComponent.hasPrefix("Install macOS ") &&
               url.lastPathComponent.hasSuffix(".app") {
                appPath = url.path
                break
            }
        }
            
        guard let path = appPath else {
            return nil
        }
            
        // Read DTPlatformVersion from Info.plist
        let infoPlistPath = "\(path)/Contents/Info.plist"
        guard let plist = NSDictionary(contentsOfFile: infoPlistPath) else {
            return nil
        }
            
        guard let verStr = plist["DTPlatformVersion"] as? String else {
            return nil
        }
        
        return SemanticVersion(from: verStr)
    }
}
