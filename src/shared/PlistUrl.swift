//
//  PlistUrl.swift
//  update-cli
//
//  Utilities for the discovery of Software Update and Software Update Enforcement Plist Files
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

enum PreferenceFile: String {
    case softwareupdate = "com.apple.softwareupdate.plist"
    case applicationaccess = "com.apple.applicationaccess.plist"
}

enum PreferenceDir: String {
    case managed = "/Library/Managed Preferences"
    case system = "/Library/Preferences"
}

enum DDMPreferencePath {
    case softwareupdate
    case custom(String)
    
    var path: String {
        switch self {
        case .softwareupdate:
            return "/var/db/softwareupdate/SoftwareUpdateDDMStatePersistence.plist"
        case .custom(let customPath):
            return customPath
        }
    }
    
    var url: URL {
        return URL(fileURLWithPath: self.path)
    }
    
    var exists: Bool {
        return FileManager().fileExists(atPath: self.path)
    }
}

enum ManagedPreferencePath {
    case applicationaccess
    case softwareupdate
    case custom(String)
        
    var path: String {
        switch self {
        case .applicationaccess:
            return "\(PreferenceDir.managed.rawValue)/\(PreferenceFile.applicationaccess.rawValue)"
        case .softwareupdate:
            return "\(PreferenceDir.managed.rawValue)/\(PreferenceFile.softwareupdate.rawValue)"
        case .custom(let customPath):
            if customPath.hasPrefix("/") {
                return customPath
            } else {
                // Appends the relative filename safely to the managed directory path
                return URL(fileURLWithPath: PreferenceDir.managed.rawValue)
                    .appendingPathComponent(customPath)
                    .path
            }
        }
    }
    
    var url: URL {
        return URL(fileURLWithPath: self.path)
    }
    
    var exists: Bool {
        return FileManager().fileExists(atPath: self.path)
    }
}

enum SystemPreferencePath {
    case softwareupdate
    case applicationaccess
    case custom(String)
        
    var path: String {
        switch self {
        case .applicationaccess:
            return "\(PreferenceDir.system.rawValue)/\(PreferenceFile.applicationaccess)"
        case .softwareupdate:
            return "\(PreferenceDir.system.rawValue)/\(PreferenceFile.softwareupdate)"
        case .custom(let customPath):
            if customPath.hasPrefix("/") {
                return customPath
            } else {
                // Appends the relative filename safely to the system directory path
                return URL(fileURLWithPath: PreferenceDir.system.rawValue)
                    .appendingPathComponent(customPath)
                    .path
            }
        }
    }
    
    var url: URL {
        return URL(fileURLWithPath: self.path)
    }
    
    var exists: Bool {
        return FileManager().fileExists(atPath: self.path)
    }
}

enum OrgPreferencePath {
    case softwareupdate
    
    var filename: String {
        let bundleName = BundleName(stringLiteral: BundleName.automatic)
        
        switch self {
            case .softwareupdate:
                return "\(bundleName).softwareupdate.plist"
        }
    }
    
    var path: String {
        if FileManager().fileExists(atPath: "\(PreferenceDir.managed.rawValue)/\(self.filename)") {
            return "\(PreferenceDir.managed.rawValue)/\(self.filename)"
        } else {
            return "\(PreferenceDir.system.rawValue)/\(self.filename)"
        }
    }
    
    var url: URL {
        return URL(fileURLWithPath: self.path)
    }
    
    var exists: Bool {
        return FileManager().fileExists(atPath: self.path)
    }
}

