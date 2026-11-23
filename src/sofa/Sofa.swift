//
//  Sofa.swift
//  update-cli
//
//  Object representing the top-level object from the MacAdmins SOFA feed.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum SofaUrl: String, ExpressibleByArgument, CaseIterable {
    case macOS = "https://sofa.macadmins.io/v2/macos_data_feed.json"
    case iOS = "https://sofa.macadmins.io/v2/ios_data_feed.json"
    case tvOS = "https://sofa.macadmins.io/v2/tvos_data_feed.json"
    case visionOS = "https://sofa.macadmins.io/v2/visionos_data_feed.json"
    
    // Generates the URL cleanly for whichever case you call
    var url: URL {
        return URL(string: self.rawValue)!
    }
}


struct Sofa: Codable {
    var OSVersions: [OSVersion]
    
    mutating func filterByAge(days: Int) {
        for index in self.OSVersions.indices {
            self.OSVersions[index].filterSecurityReleases { release in
                return release.releaseDate.age >= days
            }
        }
        
        // Remove OSVersions with no security releases after filtering
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    // Generic filter method that can be reused
    mutating func filterByDevice(device: String) {
        for index in self.OSVersions.indices {
            let base: Bool = self.OSVersions[index].latest?.isSupportsDevice(device: device, baseVal: true) ?? true
            self.OSVersions[index].filterSecurityReleases { release in
                return release.isSupportsDevice(device: device, baseVal: base)
            }
        }
        // Remove OSVersions with no security releases after filtering
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    mutating func filterByVersion(version: SemanticVersionRange) {
        for index in self.OSVersions.indices {
            self.OSVersions[index].filterSecurityReleases { release in
                return release.isVersion(version: version)
            }
        }
        // Remove OSVersions with no security releases after filtering
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    /// Removes OSVersion entries that do not match the given supported model identifier
    /// - Parameter identifier: The identifier string to match against supported models
    mutating func filterByModel(_ identifier: String) {
        // Filter each OSVersion's security releases based on the identifier
        for index in self.OSVersions.indices {
            if !self.OSVersions[index].isSupportsModel(identifier: identifier) {
                self.OSVersions[index].securityReleases.removeAll()
            }
        }
        
        // Remove OSVersions with no security releases after filtering
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    // Add more filter methods as needed
    mutating func filterBySecurityInfo(containing text: String) {
        for index in self.OSVersions.indices {
            self.OSVersions[index].filterSecurityReleases { release in
                return release.securityInfo.contains(text)
            }
        }
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    mutating func filterByCVECount(minimum count: Int) {
        for index in self.OSVersions.indices {
            self.OSVersions[index].filterSecurityReleases { release in
                return release.uniqueCVEsCount >= count
            }
        }
        self.OSVersions = self.OSVersions.filter { $0.securityReleases.count > 0 }
    }
    
    mutating func filterBySettings(settings: SoftwareUpdateGlobalSettings, compare: SemanticVersion?) {
        var delay: Int = 0
        let installed: SemanticVersion = compare ?? MacVersion.local
        
        if let latest = self.latest()?.productVersion {
            if(latest.major > installed.major) {
                delay = settings.deferrals.majorPeriodInDays
            }
            
            if latest.major == installed.major && latest.minor > installed.minor {
                delay = settings.deferrals.minorPeriodInDays
            }
            
            if latest.major == installed.major && latest.minor == installed.minor && latest.patch > installed.patch {
                delay = settings.deferrals.systemPeriodInDays
            }
            
            self.filterByAge(days: delay)
        }
    }
    
    public func latest() -> SecurityRelease? {
        guard let firstVer = self.OSVersions.first else {
            return nil
        }
        
        guard let firstRel = firstVer.securityReleases.first else {
            return nil
        }
        
        return firstRel
    }
    
    public func forModel(identifier: String) -> SecurityRelease? {
        var this: Sofa = self
        this.filterByModel(identifier)
        
        return this.latest()
    }
    
    public func forModel(identifier: MacModelIdentifier) -> SecurityRelease? {
        return self.forModel(identifier: identifier.model)
    }
    
    public func forDevice(device: String) -> SecurityRelease? {
        var this: Sofa = self
        this.filterByDevice(device: device)
        
        return this.latest()
    }
    
    public func forDevice(device: MacDevice) -> SecurityRelease? {
        return self.forDevice(device: device.device)
    }
    
    public func forSettings(settings: SoftwareUpdateGlobalSettings, compare: SemanticVersion?) -> SecurityRelease? {
        var this: Sofa = self
        this.filterBySettings(settings: settings, compare: compare)
        
        return this.latest()
    }
    
    public func forVersion(compare: SemanticVersion?) -> SecurityRelease? {
        let installed: SemanticVersion = compare ?? MacVersion.local
        
        guard let range: SemanticVersionRange = SemanticVersionRange(from: "\(installed.major).\(installed.minor).\(installed.patch)") else {
            return nil
        }
        
        return self.forVersion(range: range)
    }
    
    public func forVersion(range: SemanticVersionRange) -> SecurityRelease? {
        
        var that: Sofa = self
        that.filterByVersion(version: range)
        
        return that.latest()
    }
}
