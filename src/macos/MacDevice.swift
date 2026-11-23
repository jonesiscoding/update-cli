//
//  MacDevice.swift
//  update-cli
//
//  Represents a Mac device name, with utilities for automatic detection.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//
//

import Foundation
import ArgumentParser

struct MacDevice: ExpressibleByArgument, Codable {
    let device: String

    // Satisfies ExpressibleByArgument
    init?(argument: String) {
        self.device = argument
    }

    init() {
        self.device = (try? MacDevice.detect()) ?? "VMA2MACOSAP"
    }

    static func detect() throws -> String {
        var size: Int = 0
        sysctlbyname("hw.target", nil, &size, nil, 0)
        
        guard size > 0 else {
            throw NSError(domain: "HardwareDetection", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to read hw.target properties."])
        }
        
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.target", &buffer, &size, nil, 0)
        
        return String(cString: buffer).uppercased()
    }
}

