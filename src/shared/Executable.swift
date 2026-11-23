//
//  ExecutableUrl.swift
//  update-cli
//
//  Utilities for discovering and handling executable file URLs
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

struct Executable {
    var path: String
    
    var url: URL {
        return URL(fileURLWithPath: self.path)
    }
    
    var exists: Bool {
        return FileManager().fileExists(atPath: self.path)
    }
}

class MacOsExecutable {
    private static let binSU: String = "/usr/sbin/softwareupdate"
    private static let binMDMC: String = "/usr/libexec/mdmclient"
    
    static var softwareupdate: Executable {
        return Executable(path: self.binSU)
    }
    
    static var mdmclient: Executable {
        return Executable(path: self.binMDMC)
    }
}
