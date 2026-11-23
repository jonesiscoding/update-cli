//
//  SemanticVersion.swift
//  update-cli
//
//  Represents a Semantic Version number.  This implementation handles macOS version numbers and is not exaustive.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

class SemanticVersion: Codable, Comparable {
    let major: Int
    let minor: Int
    let patch: Int
    let build: String
    
    init(major: Int, minor: Int, patch: Int, build: String?) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.build = build ?? ""
    }
    
    init?(from string: String) {
        var working = string
        working = working.trimmingPrefix("Version").trimmingPrefix("v").trimmingCharacters(in: .whitespaces)
        let parts = working.split(separator: " ").map { String($0) }
        let components = parts[0].split(separator: ".").map { String($0) }
        guard components.count >= 1 else { return nil }
        
        // Major
        guard let major = Int(components[0]) else {
            return nil
        }
        
        // Minor
        let minor = components.count > 1 ? Int(components[1]) ?? 0 : 0
        
        // Patch
        let patch = components.count > 2 ? Int(components[2]) ?? 0 : 0
        
        // Build
        let build = parts.count > 1 ? SemanticVersion.extractBuild(from: parts[1]) ?? "" : ""

        self.major = major
        self.minor = minor
        self.patch = patch
        self.build = build
    }
    
    static func extractBuild(from input: String) -> String? {
        let regex = try! NSRegularExpression(pattern: "Build\\s+([A-Z0-9]+)")
        let range = NSRange(location: 0, length: input.utf16.count)
        
        if let match = regex.firstMatch(in: input, options: [], range: range) {
            // Get the range of the captured group (index 1)
            let groupRange = match.range(at: 1)
            // Extract the substring using the range
            return String(input[Range(groupRange, in: input)!])
        }
        
        return nil
    }

    
    required init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let versionString = try container.decode(String.self)
        guard let parsedVersion = SemanticVersion(from: versionString) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid semantic version string format: \(versionString)"
            )
        }
        
        self.major = parsedVersion.major
        self.minor = parsedVersion.minor
        self.patch = parsedVersion.patch
        self.build = parsedVersion.build
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        let versionString = "\(major).\(minor).\(patch)"
        try container.encode(versionString)
    }
    
    // Comparable
    
    static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major {
            return lhs.major < rhs.major
        }
        if lhs.minor != rhs.minor {
            return lhs.minor < rhs.minor
        }
        return lhs.patch < rhs.patch
    }
    
    static func == (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        return lhs.major == rhs.major && lhs.minor == rhs.minor && lhs.patch == rhs.patch
    }
}
