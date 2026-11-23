//
//  ManagedSoftwareUpdate.swift
//  update-cli
//
//  Object struct representing a ManagedSoftwareUpdatePlan in the JAMF Pro API
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-11 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

struct ManagedSoftwareUpdatePlan: Codable {
    let id: String?
    let devices: [PlanDevice]
    let config: PlanConfig
    
    init(config: PlanConfig, devices: [PlanDevice] = []) {
        self.id = nil
        self.devices = devices.isEmpty ? [PlanDevice()] : devices
        self.config = config
    }
}

struct PlanDevice: Codable {
    enum DeviceType: String, Codable {
        case computer = "COMPUTER"
        case mobile = "MOBILE"
        case tv = "TV"
    }
    
    let type: DeviceType
    let id: String?
    let name: String?
    
    init(type: DeviceType = .computer, id: String? = nil, name: String? = nil) {
        self.type = type
        self.id = id
        self.name = name
    }
}

enum PlanConfigVersionType: String, Codable, EnumerableFlag {
    case major = "LATEST_MAJOR"
    case minor = "LATEST_MINOR"
    case any = "LATEST_ANY"
    case specific = "SPECIFIC_VERSION"
    case custom = "CUSTOM_VERISON"
    case unknown = "UNKNOWN"
}

enum UpdateAction: String, Codable, ExpressibleByArgument {
    case downloadOnly = "DOWNLOAD_ONLY"
    case downloadInstall = "DOWNLOAD_INSTALL"
    case downloadInstallAllowDeferral = "DOWNLOAD_INSTALL_ALLOW_DEFERRAL"
    case downloadInstallRestart = "DOWNLOAD_INSTALL_RESTART"
    case downloadInstallSchedule = "DOWNLOAD_INSTALL_SCHEDULE"
    case unknown = "UNKNOWN"
}

struct PlanConfig: Codable {
    /// Explicitly make properties private(set) or constants so they cannot be corrupted externally
    let updateAction: UpdateAction
    private(set) var versionType: PlanConfigVersionType
    private(set) var specificVersion: SemanticVersion?
    private(set) var buildVersion: String?
    private(set) var maxDeferrals: Int?
    private(set) var forceInstallLocalDateTime: Date?
    
    /// Ensures the correct date format
    func encode(to encoder: Encoder) throws {
       var container = encoder.container(keyedBy: CodingKeys.self)
       
        try container.encode(self.versionType, forKey: .versionType)
        try container.encode(self.updateAction, forKey: .updateAction)
        try container.encodeIfPresent(self.maxDeferrals, forKey: .maxDeferrals)
        try container.encodeIfPresent(self.specificVersion, forKey: .specificVersion)
        try container.encodeIfPresent(self.buildVersion, forKey: .buildVersion)
       
        // Convert Date to a format appropriate for JSON
        if let date = self.forceInstallLocalDateTime {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone.current
            try container.encode(formatter.string(from: date), forKey: .forceInstallLocalDateTime)
        }
   }
    
    /// Private initializer, forcing the use of the public factory methods to ensure a complete object
    private init(action: UpdateAction = .downloadInstallSchedule, type: PlanConfigVersionType = .any) {
        self.updateAction = action
        self.versionType = type
    }
    
    /// Convenience function for a date from one hour ago.
    static var now: Date {
        guard let dateNow: Date = Calendar.current.date(byAdding: .hour, value: -1, to: Date()) else {
            return Date()
        }
        
        return dateNow
    }
    
    /// Private method used by other factory methods for consistency
    private static func flexible(action: UpdateAction, type: PlanConfigVersionType) -> PlanConfig {
        var config: PlanConfig = PlanConfig(action: action)
        config.versionType = type
        return config
    }
    
    /// Private method used by other factory methods for consistency
    private static func flexible(action: UpdateAction, version: SemanticVersion?, build: String?) -> PlanConfig {
        var config: PlanConfig = PlanConfig(action: action)
        if let ver: SemanticVersion = version {
            config.versionType = .specific
            config.specificVersion = ver
            config.buildVersion = build
        } else {
            config.versionType = .any
        }
        
        return config
    }
    
    /// Factory method to generate a DOWNLOAD_ONLY payload with a specific version
    static func download(version: SemanticVersion?, build: String?) -> PlanConfig {
        return PlanConfig.flexible(action: .downloadOnly, version: version, build: build)
    }
    
    /// Factory to generate a DOWNLOAD_ONLY payload w/  LATEST_ANY, LATEST_MAJOR, LATEST_MINOR version options
    static func download(type: PlanConfigVersionType) throws -> PlanConfig {
        switch type {
        case .specific:
            throw JamfError.custom("PlanConfigVersionType.specific requires a specific version.")
        default:
            return PlanConfig.flexible(action: .downloadOnly, type: type)
        }
    }

    /// Factory method to generate a DOWNLOAD_INSTALL payload with a specific version
    static func install(version: SemanticVersion?, build: String?) -> PlanConfig {
        return PlanConfig.flexible(action: .downloadInstall, version: version, build: build)
    }
    
    /// Factory for a DOWNLOAD_INSTALL payload w/  LATEST_ANY, LATEST_MAJOR, LATEST_MINOR version options
    static func install(type: PlanConfigVersionType) throws -> PlanConfig {
        switch type {
        case .specific:
            throw JamfError.custom("PlanConfigVersionType.specific requires a specific version.")
        default:
            return PlanConfig.flexible(action: .downloadInstall, type: type)
        }
    }
    
    /// Factory method to generate a DOWNLOAD_INSTALL_RESTART payload with a specific version
    static func restart(version: SemanticVersion?, build: String?) -> PlanConfig {
        return PlanConfig.flexible(action: .downloadInstallRestart, version: version, build: build)
    }
    
    /// Factory for DOWNLOAD_INSTALL_RESTART payload w/  LATEST_ANY, LATEST_MAJOR, LATEST_MINOR version options
    static func restart(type: PlanConfigVersionType) throws -> PlanConfig {
        switch type {
        case .specific:
            throw JamfError.custom("PlanConfigVersionType.specific requires a specific version.")
        default:
            return PlanConfig.flexible(action: .downloadInstallRestart, type: type)
        }
    }
    
    /// Factory which chooses either a DOWNLOAD_INSTALL_RESTART payload or a DOWNLOAD_INSTALL_SCHEDULE payload
    /// based on the current macOS version.  Payload includes a specifc macOS version option.
    static func now(version: SemanticVersion?, build: String?) -> PlanConfig {
        if MacVersion.local.major >= 15 {
            return PlanConfig.scheduled(date: PlanConfig.now, requested: version, build: build)
        }
        
        return PlanConfig.restart(version: version, build: build)
    }
    
    /// Factory which chooses either a DOWNLOAD_INSTALL_RESTART payload or a DOWNLOAD_INSTALL_SCHEDULE payload
    /// based on the current macOS version.  Payload includes the LATEST_ANY, LATEST_MAJOR, or LATEST_MINOR version option.
    static func now(type: PlanConfigVersionType) throws -> PlanConfig {
        if MacVersion.local.major >= 15 {
            return try PlanConfig.scheduled(date: PlanConfig.now, type: type)
        }
            
        return try PlanConfig.restart(type: type)

    }
    
    /// Factory method to generate a DOWNLOAD_INSTALL_ALLOW_DEFERRAL payload with a specific version
    static func deferred(maxDeferrals: Int, version: SemanticVersion?, build: String?) -> PlanConfig {
        var config: PlanConfig = PlanConfig.flexible(action: .downloadInstallAllowDeferral, version: version, build: build)
        config.maxDeferrals = maxDeferrals
        
        return config
    }
    
    /// Factory for DOWNLOAD_INSTALL_ALLOW_DEFERRAL payload
    /// w/  LATEST_ANY, LATEST_MAJOR, LATEST_MINOR version options
    public static func deferred(maxDeferrals: Int, type: PlanConfigVersionType) throws -> PlanConfig {
        switch type {
            case .specific:
                throw JamfError.custom("The 'PlanConfigVersionType.specific' requires a specific version.")
            default:
                var config: PlanConfig = PlanConfig.flexible(action: .downloadInstallAllowDeferral, type: type)
                config.maxDeferrals = maxDeferrals
                
                return config
        }
    }
    
    /// Factory for a DOWNLOAD_INSTALL_SCHEDULE payload,  includein a specifc macOS version option.
    public static func scheduled(date: Date, type: PlanConfigVersionType) throws -> PlanConfig {
        switch type {
            case .specific:
                throw JamfError.custom("The 'PlanConfigVersionType.specific' requires a specific version.")
            default:
                var config: PlanConfig = PlanConfig.flexible(action: .downloadInstallSchedule, type: type)
                config.forceInstallLocalDateTime = date
                
                return config
        }
    }
    
    /// Factory for a DOWNLOAD_INSTALL_SCHEDULE payload, w/ LATEST_ANY, LATEST_MAJOR, LATEST_MINOR version option.
    public static func scheduled(date: Date, requested: SemanticVersion?, build: String? ) -> PlanConfig {
        var config: PlanConfig = PlanConfig.flexible(action: .downloadInstallSchedule, version: requested, build: build)
        config.forceInstallLocalDateTime = date
        
        return config
    }
}
