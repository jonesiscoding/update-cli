//
//  OSVersion.swift
//  update-cli
//
//  Object representing the OSVersion object from the MadAdmins SOFA feed.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

struct OSVersion: Codable {
    let name: String
    let supportedModels: [MacModel]
    var latest: LatestRelease?
    var securityReleases: [SecurityRelease]
    
    // Add a method to filter security releases
    mutating func filterSecurityReleases(by predicate: (MacOsReleaseProtocol) -> Bool) {
        self.securityReleases = self.securityReleases.filter(predicate)
    }
    
    func isSupportsModel(identifier: String) -> Bool {
        return supportedModels.contains { model in
            model.identifiers.keys.contains(identifier)
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case name = "OSVersion"
        case latest = "Latest"
        case securityReleases = "SecurityReleases"
        case supportedModels = "SupportedModels"
    }
}


