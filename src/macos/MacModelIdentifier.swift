//
//  MacModelIdentifier.swift
//  update-cli
//
//  Represents a Mac model identifier, with utilities for automatic detection.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

struct MacModelIdentifier: ExpressibleByArgument, Hashable, Codable {
    let model: String

    // Satisfies ExpressibleByArgument
    init?(argument: String) {
        self.model = argument
    }

    init() {
        self.model = (try? MacModelIdentifier.detect()) ?? "UNKNOWN_MAC"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.model = try container.decode(String.self)
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(model)
    }

    static func detect() throws -> String {
        var size: Int = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        
        guard size > 0 else {
            throw ValidationError("Failed to read local system hardware properties.")
        }
        
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.model", &buffer, &size, nil, 0)
        
        return String(cString: buffer)
    }
}
