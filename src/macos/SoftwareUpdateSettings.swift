//
//  SoftwareUpdateSettings.swift
//  update-cli
//
//  Represents the global settings for macOS software updates, including deferral periods, automatic actions, and notifications.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

extension Date {
    /// Parses a string formatted in Apple's custom local DDM RFC 3339 variant (yyyy-MM-dd'T'HH:mm:ss).
    /// - Parameter ddmString: The raw string extracted from the plist payload.
    /// - Returns: A validated Date object, or nil if the formatting doesn't match.
    static func fromDDMString(_ ddmString: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX") // Protects against regional device clock settings
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        formatter.timeZone = TimeZone.current
        
        return formatter.date(from: ddmString)
    }
}

struct SoftwareUpdateDDMStatePersistence: Codable {
    let policyFields: SUCorePersistedStatePolicyFields
    
    enum CodingKeys: String, CodingKey {
        case policyFields = "SUCorePersistedStatePolicyFields"
    }
}

struct SUCorePersistedStatePolicyFields: Codable {
    let declarations: [String: SoftwareUpdateEnforcementSpecific]?
    let globalSettings: SoftwareUpdateGlobalSettings
    
    enum CodingKeys: String, CodingKey {
        case declarations = "Declarations"
        case globalSettings = "SUCoreDDMDeclarationGlobalSettings"
    }
}

struct SoftwareUpdateEnforcementSpecific: Codable {
    let rmStoreDeclarationKey: String?
    let targetLocalDateTime: Date
    let targetOSVersion: SemanticVersion
    let targetBuildVersion: String?
    let detailsURL: URL?
    
    enum CodingKeys: String, CodingKey {
        case rmStoreDeclarationKey = "RMStoreDeclarationKey"
        case targetLocalDateTime = "TargetLocalDateTime"
        case targetOSVersion = "TargetOSVersion"
        case targetBuildVersion = "TargetBuildVersion"
        case detailsURL = "DetailsURL"
    }
    
    init(date: Date, version: SemanticVersion, build: String?, url: URL? ) {
        self.targetLocalDateTime = date
        self.targetOSVersion = version
        self.targetBuildVersion = build
        self.detailsURL = url
        self.rmStoreDeclarationKey = nil
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Strings
        self.rmStoreDeclarationKey = try container.decode(String.self, forKey: .rmStoreDeclarationKey)
        self.targetBuildVersion = try container.decodeIfPresent(String.self, forKey: .targetBuildVersion)
        
        // Version
        self.targetOSVersion = try container.decode(SemanticVersion.self, forKey: .targetOSVersion)
        
        // Date
        let dateString = try container.decode(String.self, forKey: .targetLocalDateTime)
        guard let date = Date.fromDDMString(dateString) else {
            throw DecodingError.dataCorruptedError(
                forKey: .targetLocalDateTime,
                in: container,
                debugDescription: "Expected date string in format yyyy-MM-dd'T'HH:mm:ss, but got '\(dateString)'"
            )
        }
        self.targetLocalDateTime = date
        
        // URL (handles potential malformed strings safely)
        if let urlString = try container.decodeIfPresent(String.self, forKey: .detailsURL) {
            self.detailsURL = URL(string: urlString)
        } else {
            self.detailsURL = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
       var container = encoder.container(keyedBy: CodingKeys.self)
       
        try container.encode(self.detailsURL, forKey: .detailsURL)
        try container.encode(self.targetBuildVersion, forKey: .targetBuildVersion)
        try container.encode(self.targetOSVersion, forKey: .targetOSVersion)
       
        // Convert Date to human-readable string format
        let date = self.targetLocalDateTime
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        try container.encode(formatter.string(from: date), forKey: .targetLocalDateTime)
   }
}

struct SoftwareUpdateGlobalSettings: Codable {
    let automaticActions: SoftwareUpdateSettingsAutomaticActions
    let rapidSecurityResponse: SoftwareUpdateSettingsRapidSecurityResponse
    let deferrals: DeferralPeriod
    let notifications: Bool
    let allowStandardUser: Bool
    
    enum ActionPosture: String, Codable {
        case allowed = "Allowed"
        case alwaysOn = "AlwaysOn"
        case alwaysOff = "AlwaysOff"
    }
    
    struct SoftwareUpdateSettingsAutomaticActions: Codable {
        let download: ActionPosture
        let installOSUpdates: ActionPosture
        let installSecurityUpdate: ActionPosture
        
        enum CodingKeys: String, CodingKey {
            case download = "Download"
            case installOSUpdates = "InstallOSUpdates"
            case installSecurityUpdate = "InstallSecurityUpdate"
        }
    }
    
    struct SoftwareUpdateSettingsRapidSecurityResponse: Codable {
        let enable: Bool
        let enableRollback: Bool
        
        enum CodingKeys: String, CodingKey {
            case enable = "Enable"
            case enableRollback = "EnableRollback"
        }
    }
    
    private enum RawPlistKeys: String, CodingKey {
        case automaticallyDownload
        case automaticallyInstallOSUpdates
        case automaticallyInstallSystemAndSecurityUpdates
        case enableRapidSecurityResponse
        case enableRapidSecurityResponseRollback
        case majorOSDeferralPeriod
        case minorOSDeferralPeriod
        case systemUpdatesDeferralPeriod
        case enableGlobalNotifications
        case allowStandardUserOSUpdates
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: RawPlistKeys.self)
        
        // Map and Parse Automatic Actions (handling Apple's Int representation safely)
        let downloadInt = try container.decodeIfPresent(Int.self, forKey: .automaticallyDownload) ?? 0
        let installOSInt = try container.decodeIfPresent(Int.self, forKey: .automaticallyInstallOSUpdates) ?? 0
        let installSecInt = try container.decodeIfPresent(Int.self, forKey: .automaticallyInstallSystemAndSecurityUpdates) ?? 0
        
        self.automaticActions = SoftwareUpdateSettingsAutomaticActions(
            download: downloadInt == 1 ? .alwaysOn : .alwaysOff,
            installOSUpdates: installOSInt == 1 ? .alwaysOn : .allowed,
            installSecurityUpdate: installSecInt == 1 ? .alwaysOn : .alwaysOff
        )
        
        self.rapidSecurityResponse = SoftwareUpdateSettingsRapidSecurityResponse(
            enable: try container.decodeIfPresent(Bool.self, forKey: .enableRapidSecurityResponse) ?? false,
            enableRollback: try container.decodeIfPresent(Bool.self, forKey: .enableRapidSecurityResponseRollback) ?? false
        )
        
        // Map Deferrals (handling Optional Int fallbacks)
        self.deferrals = DeferralPeriod(
            majorPeriodInDays: try container.decodeIfPresent(Int.self, forKey: .majorOSDeferralPeriod) ?? 0,
            minorPeriodInDays: try container.decodeIfPresent(Int.self, forKey: .minorOSDeferralPeriod) ?? 0,
            systemPeriodInDays: try container.decodeIfPresent(Int.self, forKey: .systemUpdatesDeferralPeriod) ?? 0
        )
        
        // Map Notifications
        self.notifications = try container.decodeIfPresent(Bool.self, forKey: .enableGlobalNotifications) ?? true
        self.allowStandardUser = try container.decodeIfPresent(Bool.self, forKey: .allowStandardUserOSUpdates) ?? true
    }
    
    init(fromLegacyManagedPlistAt accessURL: URL, managedSUURL: URL, unmanagedSUURL: URL) throws {
        let accessData = try Data(contentsOf: accessURL)
        let accessPlist = try PropertyListDecoder().decode(LegacyApplicationAccessPlist.self, from: accessData)
        
        // Decode both plist layers separately to allow per-key fallback mapping
        let managedSU = (try? Data(contentsOf: managedSUURL)).flatMap { try? PropertyListDecoder().decode(LegacySoftwareUpdatePlist.self, from: $0) }
        let unmanagedSU = (try? Data(contentsOf: unmanagedSUURL)).flatMap { try? PropertyListDecoder().decode(LegacySoftwareUpdatePlist.self, from: $0) }
        
        // Per-Key Coalescing Loop: Check managed first, then unmanaged fallback
        let autoCheckEnabled = managedSU?.AutomaticCheckEnabled ?? unmanagedSU?.AutomaticCheckEnabled
        let autoDownload = managedSU?.AutomaticDownload ?? unmanagedSU?.AutomaticDownload
        let autoInstallOS = managedSU?.AutomaticallyInstallMacOSUpdates ?? unmanagedSU?.AutomaticallyInstallMacOSUpdates
        let configDataInstall = managedSU?.ConfigDataInstall ?? unmanagedSU?.ConfigDataInstall
        let criticalUpdateInstall = managedSU?.CriticalUpdateInstall ?? unmanagedSU?.CriticalUpdateInstall
        
        // Deferrals Processing
        let majorDays = (accessPlist.forceDelayedMajorSoftwareUpdates == true) ? (accessPlist.enforcedSoftwareUpdateMajorOSDeferredInstallDelay ?? 30) : 0
        let minorDays = (accessPlist.forceDelayedSoftwareUpdates == true) ? (accessPlist.enforcedSoftwareUpdateMinorOSDeferredInstallDelay ?? 30) : 0
        let appDays   = (accessPlist.forceDelayedAppSoftwareUpdates == true) ? (accessPlist.enforcedSoftwareUpdateNonOSDeferredInstallDelay ?? 30) : 0
        
        self.deferrals = DeferralPeriod(
            majorPeriodInDays: majorDays,
            minorPeriodInDays: minorDays,
            systemPeriodInDays: appDays
        )
        
        // Posture Normalization based on evaluated keys
        let downloadPosture: ActionPosture = (autoDownload == true) ? .alwaysOn : .alwaysOff
        let osInstallPosture: ActionPosture = (autoInstallOS == true) ? .alwaysOn : .alwaysOff
        let securityInstallPosture: ActionPosture = (criticalUpdateInstall == true || configDataInstall == true) ? .alwaysOn : .alwaysOff
        
        self.automaticActions = SoftwareUpdateSettingsAutomaticActions(
            download: downloadPosture,
            installOSUpdates: osInstallPosture,
            installSecurityUpdate: securityInstallPosture
        )
        
        self.notifications = autoCheckEnabled ?? true
        self.allowStandardUser = true
        self.rapidSecurityResponse = SoftwareUpdateSettingsRapidSecurityResponse(enable: criticalUpdateInstall ?? true, enableRollback: false)
    }

}

enum SoftwareUpdateGlobalSettingsFactory: Equatable {
    case legacy
    case modern
    case auto
    case custom(String)
    
    func build() throws -> SoftwareUpdateGlobalSettings {
        if let ddm = self.ddmPath() {
            if ddm.exists && !(.legacy ~= self) {
                guard let rawData = try? Data(contentsOf: ddm.url) else {
                    throw SoftwareUpdateSettingsError.custom("Could not load the contents of \(ddm.path)")
                }
                
                guard let parsedPlist = try? PropertyListDecoder().decode(SoftwareUpdateDDMStatePersistence.self, from: rawData) else {
                    throw SoftwareUpdateSettingsError.custom("Could not decode the contents of \(ddm.path)")
                }
                
                return parsedPlist.policyFields.globalSettings
            }
        }
        
        let access = ManagedPreferencePath.applicationaccess.url
        let managed = ManagedPreferencePath.softwareupdate.url
        let unmanaged = SystemPreferencePath.softwareupdate.url
        
        return try SoftwareUpdateGlobalSettings(fromLegacyManagedPlistAt: access, managedSUURL: managed, unmanagedSUURL: unmanaged)
    }
    
    func ddmPath() -> DDMPreferencePath? {
        switch self {
        case .legacy:
            return nil
        case .modern:
            return DDMPreferencePath.softwareupdate
        case .auto:
            return DDMPreferencePath.softwareupdate
        case .custom(let customPath):
            return DDMPreferencePath.custom(customPath)
        }
    }
}


// Legacy Device Schema (Source 1: Profile ApplicationAccess Model)
struct LegacyApplicationAccessPlist: Codable {
    let forceDelayedMajorSoftwareUpdates: Bool?
    let enforcedSoftwareUpdateMajorOSDeferredInstallDelay: Int?
    let forceDelayedSoftwareUpdates: Bool?
    let enforcedSoftwareUpdateMinorOSDeferredInstallDelay: Int?
    let forceDelayedAppSoftwareUpdates: Bool?
    let enforcedSoftwareUpdateNonOSDeferredInstallDelay: Int?
}

// Legacy Device Schema (Source 2: Individual SoftwareUpdate Keys)
struct LegacySoftwareUpdatePlist: Codable {
    let AutomaticCheckEnabled: Bool?
    let AutomaticDownload: Bool?
    let AutomaticallyInstallMacOSUpdates: Bool?
    let AutomaticallyInstallAppUpdates: Bool?
    let ConfigDataInstall: Bool?
    let CriticalUpdateInstall: Bool?
    let AllowPreReleaseInstallation: Bool?
}

struct DeferralPeriod: Codable {
    let majorPeriodInDays: Int
    let minorPeriodInDays: Int
    let systemPeriodInDays: Int
    
    enum CodingKeys: String, CodingKey {
        case majorPeriodInDays = "MajorPeriodInDays"
        case minorPeriodInDays = "MinorPeriodInDays"
        case systemPeriodInDays = "SystemPeriodInDays"
    }
    
    public func resolve(current: SemanticVersion, target: SemanticVersion) -> Int {
        if target > current {
            if target.major == current.major && target.minor == current.minor {
                if target.patch > current.patch {
                    return self.systemPeriodInDays
                }
            }
            
            if target.major == current.major && target.minor > current.minor {
                return self.minorPeriodInDays
            }
            
            if target.major > current.major {
                return self.majorPeriodInDays
            }
        }
        
        return 0
    }
}
