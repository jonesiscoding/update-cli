//
//  SemanticVersionRange.swift
//  update-cli
//
//  Represents a Semantic Version comparison range
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

class SemanticVersionRange: Codable, Comparable, ExpressibleByArgument  {
    enum RangeType: Codable {
        case caret
        case tilde
        case exact
        case any
        case gt
        case lt
        case gte
        case lte
    }
    
    public let rangeType: RangeType
    public let version: SemanticVersion
    
    required init?(argument: String) {
        guard let obj = SemanticVersionRange(from: argument) else {
            return nil
        }
        
        self.rangeType = obj.rangeType
        self.version = obj.version
    }
    
    init?(from string: String) {
        // Handle different range formats
        let versionString: String
        if string.hasPrefix(">=") {
            self.rangeType = .gte
            versionString = String(string.dropFirst(2).trimmingCharacters(in: .whitespaces))
        } else if string.hasPrefix("<=") {
            self.rangeType = .lte
            versionString = String(string.dropFirst(2).trimmingCharacters(in: .whitespaces))
        } else if string.hasPrefix("<") {
            self.rangeType = .lt
            versionString = String(string.dropFirst().trimmingCharacters(in: .whitespaces))
        } else if string.hasPrefix(">") {
            self.rangeType = .gt
            versionString = String(string.dropFirst().trimmingCharacters(in: .whitespaces))
        } else if string.hasPrefix("^") {
            self.rangeType = .caret
            versionString = String(string.dropFirst())
        } else if string.hasPrefix("~") {
            self.rangeType = .tilde
            versionString = String(string.dropFirst())
        } else if string.contains("x") || string.contains("*") {
            let components = string.replacingOccurrences(of: ".*", with: ".x").split(separator: ".").map { String($0) }
            if components[0].contains("x") {
                // wildcard major means anything goes
                self.rangeType = .any
                versionString = "1.0"
            } else if components[1].contains("x") {
                // 1.x is the same as ^1.0
                self.rangeType = .caret
                versionString = "\(components[0]).0"
            } else if components[2].contains("x") {
                // 1.1.x is same as ~1.1.0
                self.rangeType = .tilde
                versionString = "\(components[0]).\(components[1]).0"
            } else {
                self.rangeType = .exact
                versionString = string.replacingOccurrences(of: ".x", with: ".0")
            }
        } else {
            // Exact version match
            self.rangeType = .exact
            versionString = string
        }
        
        guard let version = SemanticVersion(from: versionString) else {
            return nil
        }
        
        self.version = version
    }
    
    public static func isRange(_ string: String) -> Bool {
        let prefixes: Array = [">=","<=","<",">","^","~","="]
        
        for prefix in prefixes {
            if string.hasPrefix(prefix) {
                return true
            }
        }
        
        return false
    }
    
    public func contains(_ version: SemanticVersion) -> Bool {
        switch rangeType {
        case .any:
            return true
        case .caret:
            // ^1.2.3 means >=1.2.3, <2.0.0
            if version.major > self.version.major {
                return false
            } else if version.major == self.version.major {
                if version.minor > self.version.minor {
                    return true
                } else if version.minor == self.version.minor {
                    return version.patch >= self.version.patch
                } else {
                    return false
                }
            } else {
                return false
            }
        case .tilde:
            // ~1.2.3 means >=1.2.3, <1.3.0
            if version.major > self.version.major {
                return false
            } else if version.major == self.version.major {
                if version.minor > self.version.minor {
                    return false
                } else if version.minor == self.version.minor {
                    return version.patch >= self.version.patch
                } else {
                    return true
                }
            } else {
                return false
            }
        case .exact:
            return version == self.version
        case .gt:
            return version > self.version
        case .gte:
            return version >= self.version
        case .lt:
            return version < self.version
        case .lte:
            return version <= self.version
        }
    }
    
    // Comparable with SemanticVersion
    
    static func < (lhs: SemanticVersionRange, rhs: SemanticVersion) -> Bool {
        // A range is "less than" a version if the version is NOT in the range
        return !lhs.contains(rhs)
    }
    
    static func < (lhs: SemanticVersion, rhs: SemanticVersionRange) -> Bool {
        // A version is "less than" a range if the version is NOT in the range
        return !rhs.contains(lhs)
    }
    
    static func > (lhs: SemanticVersionRange, rhs: SemanticVersion) -> Bool {
        // A range is "greater than" a version if the version IS in the range
        return lhs.contains(rhs)
    }
    
    static func > (lhs: SemanticVersion, rhs: SemanticVersionRange) -> Bool {
        // A version is "greater than" a range if the version IS in the range
        return rhs.contains(lhs)
    }
    
    static func == (lhs: SemanticVersionRange, rhs: SemanticVersion) -> Bool {
        // A range equals a version if the version is in the range
        return lhs.contains(rhs)
    }
    
    static func == (lhs: SemanticVersion, rhs: SemanticVersionRange) -> Bool {
        // A version equals a range if the version is in the range
        return rhs.contains(lhs)
    }
    
    // Comparable with SemanticVersionRange
    
    static func < (lhs: SemanticVersionRange, rhs: SemanticVersionRange) -> Bool {
        // For simplicity, we'll compare based on version values
        // In a real implementation, this would be more complex
        return lhs.version < rhs.version
    }
    
    static func == (lhs: SemanticVersionRange, rhs: SemanticVersionRange) -> Bool {
        // Two ranges are equal if they represent the same version or range
        return lhs.rangeType == rhs.rangeType && lhs.version == rhs.version
    }
    
    static func > (lhs: SemanticVersionRange, rhs: SemanticVersionRange) -> Bool {
        // A range is "greater than" another if it's more restrictive (smaller)
        return rhs < lhs
    }
}
