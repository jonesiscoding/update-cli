//
//  OrganizationBundle.swift
//  update-cli
//
//  Represents a bundle name based on a reverse domain structure
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

struct BundleName: ExpressibleByStringLiteral, CustomStringConvertible, LosslessStringConvertible {
    var value: String
    
    static var automatic: String {
        if let bundleName = DeviceName.bundle {
            return bundleName
        }
        
        if let bundleName = JamfUrl.bundle {
            return bundleName
        }
        
        return "org.bundle"
    }
    
    // ExpressibleByStringLiteral
    init(stringLiteral value: String) {
        self.value = value
    }
    
    // CustomStringConvertible & LosslessStringConvertible
    // Controls how the struct behaves inside print() or string interpolation
    var description: String {
        return value
    }
    
    // Required by LosslessStringConvertible
    init?(_ description: String) {
        self.value = description
    }
}
