//
//  SoftwareUpdatePlan.swift
//  update-cli
//
//  Represents an organizational software update plan for macOS devices, including deferral and enforcement policies.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//


import Foundation
import ArgumentParser

enum EnforcementAction: String, CaseIterable, Codable, EnumerableFlag {
    case deferral
    case enforce
    case notify
}

struct Installer: Codable {
    let name: String
    let version: String
    var filename: String {
        return "\(self.name.lowercased().replacingOccurrences(of: " ", with: "-"))-\(version).pkg"
    }
}

struct OrganizationSoftwareUpdate: Decodable {
    let deviceId: String?
    let assignedUser: String?
    let detailsUrl: String?
    let targetOsVersionRange: String?
    let targetHour: Int?
    let targetMinute: Int?
    let notify: DeferralPeriod?
    let enforce: DeferralPeriod?
    let remoteInstallers: String?
    let versions: [Installer]?
}


struct SoftwareUpdatePlan: Codable {
    var targetOsVersionRange: SemanticVersionRange?
    var targetHour: Int
    var targetMinute: Int
    var infoUrl: URL?
    var deferral: DeferralPeriod
    var enforce: DeferralPeriod
    var notify: DeferralPeriod
    
    private static func settings() -> SoftwareUpdateGlobalSettings? {
        return try? SoftwareUpdateGlobalSettingsFactory.auto.build()
    }

    init(fromOrgPlist url: URL) throws {
        let rawData = try Data(contentsOf: url)
        let parsed = try PropertyListDecoder().decode(OrganizationSoftwareUpdate.self, from: rawData)
        let defaultPeriod = DeferralPeriod(majorPeriodInDays: 0, minorPeriodInDays: 0, systemPeriodInDays: 0)
        
        self.targetHour = parsed.targetHour ?? 19
        self.targetMinute = parsed.targetMinute ?? 00
        
        if let strRange = parsed.targetOsVersionRange {
            self.targetOsVersionRange = SemanticVersionRange(from: strRange)
        }
        
        
        if let deferral = SoftwareUpdatePlan.settings()?.deferrals {
            self.deferral = deferral
        } else {
            self.deferral = defaultPeriod
        }
        
        self.notify = parsed.notify ?? defaultPeriod
        self.enforce = parsed.enforce ?? defaultPeriod
        
        if let strUrl = parsed.detailsUrl {
            self.infoUrl = URL(string: strUrl)
        }
    }
    
    public func targetLocalDateTime(_ type: EnforcementAction, target: MacOsReleaseProtocol, dateOverride: Date?) -> Date {
        let days = self.targetDays(release: target, type: type)
        let useDate = dateOverride ?? target.releaseDate.date
        
        guard let rawDate = Calendar.current.date(byAdding: .day, value: days, to: useDate) else {
            return useDate
        }

        guard let targetDate = Calendar.current.date(bySettingHour: self.targetHour, minute: self.targetMinute, second: 0, of: rawDate) else {
            return rawDate
        }
        
        return targetDate
    }
    
    func targetDays(release: MacOsReleaseProtocol, type: EnforcementAction = .deferral) -> Int  {
        let installed = MacVersion.local
        let target = release.productVersion
        
        if(target.major > installed.major) {
            switch type {
            case .deferral:
                return self.deferral.majorPeriodInDays
            case .enforce:
                return self.deferral.majorPeriodInDays + self.enforce.majorPeriodInDays
            case .notify:
                return self.deferral.majorPeriodInDays + self.notify.majorPeriodInDays
            }
        }
        
        if target.major == installed.major && target.minor > installed.minor {
            switch type {
            case .deferral:
                return self.deferral.minorPeriodInDays
            case .enforce:
                return self.deferral.minorPeriodInDays + self.enforce.minorPeriodInDays
            case .notify:
                return self.deferral.minorPeriodInDays + self.notify.minorPeriodInDays
            }
        }
        
        if target.major == installed.major && target.minor == installed.minor && target.patch > installed.patch {
            switch type {
                case .deferral:
                    return self.deferral.systemPeriodInDays
                case .enforce:
                    return self.deferral.systemPeriodInDays + self.enforce.systemPeriodInDays
                case .notify:
                    return self.deferral.systemPeriodInDays + self.notify.systemPeriodInDays
            }
        }
        
        return 0
    }
    
    public func detailsUrl(release: MacOsReleaseProtocol) -> URL? {
        return self.infoUrl
    }
}
