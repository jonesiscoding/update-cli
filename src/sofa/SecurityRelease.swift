//
//  SecurityRelease.swift
//  update-cli
//
//  Object representing a SecurityRelease in the MacAdmins SOFA feed.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

struct CVEData: Codable {
    let nistURL: String?
    let activelyExploited: Bool?
    let inKEV: Bool?
    let severity: String?
    
    enum CodingKeys: String, CodingKey {
        case nistURL = "NISTURL"
        case activelyExploited = "ActivelyExploited"
        case inKEV = "InKEV"
        case severity = "Severity"
    }
}

// For the top-level structure that contains the CVEs dictionary
struct CVEContainer: Codable {
    // This will hold the key-value dictionary parsed out of the JSON block
    let cves: [String: CVEData]
    
    init(from decoder: Decoder) throws {
        // Open a single value container to grab the raw object directly
        let container = try decoder.singleValueContainer()
        
        // Decode the dictionary. If it is empty "CVEs": {}, it safely initializes as [:]
        if let decodedDict = try? container.decode([String: CVEData].self) {
            self.cves = decodedDict
        } else {
            self.cves = [:]
        }
    }
    
    // Manual encoder protocol matching the custom decoder step
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(cves)
    }
}

class SupercedingRelease: Codable {
    var productVersion: SemanticVersion
    var releaseDate: ReleaseDate
    var build: String?
    var daysLater: Int
    
    enum CodingKeys: String, CodingKey {
        case productVersion = "ProductVersion"
        case releaseDate = "ReleaseDate"
        case build = "Build"
        case daysLater = "DaysLater"
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.productVersion = try container.decode(SemanticVersion.self, forKey: .productVersion)
        self.releaseDate = try container.decode(ReleaseDate.self, forKey: .releaseDate)

        // 4. Ints and Optionals
        self.daysLater = try container.decodeIfPresent(Int.self, forKey: .daysLater) ?? 0
        self.build = try container.decodeIfPresent(String.self, forKey: .build)
    }
}

protocol MacOsReleaseProtocol: Codable {
    var updateName: String { get }
    var productName: String { get }
    var productVersion: SemanticVersion { get }
    var releaseDate: ReleaseDate { get }
    var releaseType: String { get }
    var securityInfo: String { get }
    var supportedDevices: [String]? { get }
    var cves: CVEContainer? { get }
    var activelyExploitedCVEs: [String]? { get }
    var uniqueCVEsCount: Int { get }
    var daysSincePreviousRelease: Int { get }
    var build: String? { get }
    
    func isSupportsDevice(device: String, baseVal: Bool) -> Bool
    func isVersion(version: SemanticVersionRange) -> Bool
}

class MacOsRelease: MacOsReleaseProtocol {
    let updateName: String
    let productName: String
    let productVersion: SemanticVersion
    let releaseDate: ReleaseDate
    let releaseType: String
    let securityInfo: String
    var supportedDevices: [String]?
    let cves: CVEContainer?
    let activelyExploitedCVEs: [String]?
    let uniqueCVEsCount: Int
    let daysSincePreviousRelease: Int
    let supercededBy: SupercedingRelease?
    let build: String?
    
    init(updateName: String, productName: String, productVersion: SemanticVersion,
            releaseDate: Date, releaseType: String, securityInfo: String,
            supportedDevices: [String], cves: CVEContainer,
            activelyExploitedCVEs: [String], uniqueCVEsCount: Int,
         daysSincePreviousRelease: Int, build: String?, supercededBy: SupercedingRelease?) {
           self.updateName = updateName
           self.productName = productName
           self.productVersion = productVersion
           self.releaseDate = ReleaseDate(releaseDate)
           self.releaseType = releaseType
           self.securityInfo = securityInfo
           self.supportedDevices = supportedDevices
           self.cves = cves
           self.activelyExploitedCVEs = activelyExploitedCVEs
           self.uniqueCVEsCount = uniqueCVEsCount
           self.daysSincePreviousRelease = daysSincePreviousRelease
           self.supercededBy = supercededBy
           self.build = build
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.updateName = try container.decodeIfPresent(String.self, forKey: .updateName) ?? ""
        self.productName = try container.decodeIfPresent(String.self, forKey: .productName) ?? ""
        self.releaseType = try container.decodeIfPresent(String.self, forKey: .releaseType) ?? ""
        self.securityInfo = try container.decodeIfPresent(String.self, forKey: .securityInfo) ?? ""
        
        self.productVersion = try container.decode(SemanticVersion.self, forKey: .productVersion)
        self.releaseDate = try container.decode(ReleaseDate.self, forKey: .releaseDate)
        
        self.supportedDevices = try container.decodeIfPresent([String].self, forKey: .supportedDevices)
        self.cves = try container.decodeIfPresent(CVEContainer.self, forKey: .cves)
        
        self.activelyExploitedCVEs = try container.decodeIfPresent([String].self, forKey: .activelyExploitedCVEs)
        
        // 4. Ints and Optionals
        self.uniqueCVEsCount = try container.decodeIfPresent(Int.self, forKey: .uniqueCVEsCount) ?? 0
        self.daysSincePreviousRelease = try container.decodeIfPresent(Int.self, forKey: .daysSincePreviousRelease) ?? 0
        self.supercededBy = try container.decodeIfPresent(SupercedingRelease.self, forKey: .supercededBy)
        self.build = try container.decodeIfPresent(String.self, forKey: .build)
    }
    
    enum CodingKeys: String, CodingKey {
        case updateName = "UpdateName"
        case productName = "ProductName"
        case productVersion = "ProductVersion"
        case releaseDate = "ReleaseDate"
        case releaseType = "ReleaseType"
        case securityInfo = "SecurityInfo"
        case supportedDevices = "SupportedDevices"
        case cves = "CVEs"
        case activelyExploitedCVEs = "ActivelyExploitedCVEs"
        case uniqueCVEsCount = "UniqueCVEsCount"
        case daysSincePreviousRelease = "DaysSincePreviousRelease"
        case supercededBy = "SupersededBy"
        case build = "Build"
    }
    
    public func isSupportsDevice (device: String, baseVal: Bool = true) -> Bool {
        guard let supported = self.supportedDevices else {
            return baseVal
        }
        
        if supported.isEmpty {
            return baseVal
        }
        
        return supported.contains(device)
    }
    
    public func isVersion(version: SemanticVersionRange) -> Bool {
        return self.productVersion == version
    }
}

class LatestRelease: MacOsRelease {
    
}

class SecurityRelease: MacOsRelease {
    
}

