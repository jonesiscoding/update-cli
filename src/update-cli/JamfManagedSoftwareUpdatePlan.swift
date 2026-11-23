//
//  JamfManagedSoftwareUpdatePlan.swift
//  update-cli
//
//  Outputs formatted JSON appropriate for a POST to api/v1/managed-software-update/plans
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum JamfError: Error {
    case custom(String)
}

enum JamfVersionType: String, EnumerableFlag {
    case any
    case major
    case minor
}

struct JamfManagedSoftwareUpdatePlan: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "jamf/pro/managed-software-update/plans",
        abstract: "Outputs formatted JSON for a POST to the JAMF Pro API managed-software-update/plans endpoint."
    )
    
    @Option(
           name: .shortAndLong,
           help: "Timestamp in 'yyyy-MM-dd HH:mm:ss' or 'yyyy-MM-dd'T'HH:mm:ss' format.",
           transform: Self.parseDate
    )
    var date: Date?
    
    @Flag(name: .long, help: "")
    var asap: Bool = false
    
    @Option(name: .long, help: "")
    var deferral: Int?
    
    @Flag(help: "")
    var type: JamfVersionType = .any
    
    @Option(name: .long, help: "")
    var device: String?
    
    @Option(name: .long, help: "")
    var version: String?
    
    @Argument(help: "")
    var action: UpdateAction?
    
    private static func parseDate(_ argument: String) throws -> Date {
       if let isoDate = Date.fromDDMString(argument) {
           return isoDate
       }

       let formatter = DateFormatter()
       formatter.locale = Locale(identifier: "en_US_POSIX")
       formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

       if let spaceDate = formatter.date(from: argument) {
           return spaceDate
       }

       throw ValidationError("Invalid date '\(argument)'. Expected 'yyyy-MM-dd HH:mm:ss' or 'yyyy-MM-dd'T'HH:mm:ss'.")
   }
    
    
    private func getConfig() throws -> PlanConfig {
        if let myVerStr: String = self.version {
            if let myVer: SemanticVersion = SemanticVersion(from: myVerStr) {
                if self.asap {
                    return PlanConfig.now(version: myVer, build: nil)
                }
                
                switch self.action {
                case .downloadOnly:
                    return PlanConfig.download(version: myVer, build: nil)
                case .downloadInstall:
                    return PlanConfig.install(version: myVer, build: nil)
                case .downloadInstallRestart:
                    return PlanConfig.restart(version: myVer, build: nil)
                case .downloadInstallAllowDeferral:
                    return PlanConfig.deferred(maxDeferrals: self.deferral ?? 5, version: myVer, build: nil)
                default:
                    if let myDate: Date = self.date {
                        return PlanConfig.scheduled(date: myDate, requested: myVer, build: nil)
                    }
                    
                    return PlanConfig.now(version: myVer, build: nil)
                }
            }
        }
        
        let myType: PlanConfigVersionType
        switch self.type {
            case .any:
                myType = .any
            case .major:
                myType = .major
            case .minor:
                myType = .minor
        }
        
        if self.asap {
            return try PlanConfig.now(type: myType)
        }
        
        switch self.action {
            case .downloadOnly:
                return try PlanConfig.download(type: myType)
            case .downloadInstall:
                return try PlanConfig.install(type: myType)
            case .downloadInstallAllowDeferral:
                return try PlanConfig.deferred(maxDeferrals: self.deferral ?? 5, type: myType)
            case .downloadInstallRestart:
                return try PlanConfig.restart(type: myType)
            case .downloadInstallSchedule:
                if let myDate: Date = self.date {
                    return try PlanConfig.scheduled(date: myDate, type: myType)
                }
                
                return try PlanConfig.now(type: myType)
            default:
                throw PlanError.custom("You must provide a plan type, date, or deferral count.")
        }
        
        
    }
    
    mutating func run() async throws {
        let config = try self.getConfig()
        let plan: ManagedSoftwareUpdatePlan
        var devices: [PlanDevice] = []
        if let deviceId = self.device {
            devices.append(PlanDevice(type: .computer, id: deviceId))
        } else {
            let rawData = try Data(contentsOf: OrgPreferencePath.softwareupdate.url)
            let parsed: OrganizationSoftwareUpdate = try PropertyListDecoder().decode(OrganizationSoftwareUpdate.self, from: rawData)
            devices.append(PlanDevice(type: .computer, id: parsed.deviceId))
        }
        
        plan = ManagedSoftwareUpdatePlan(config: config, devices: devices)
        
        do {
            // Output JSON
            let jq: JQ = try JQ(obj: plan, query: ".")
            let output = await jq.run()
            
            print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        } catch {
            print("Error loading sofa: \(error)")
        }

    }
}
