//
//  VersionsCommand.swift
//  update-cli
//
//  Displays eligible and available macOS releases using JSON data from MacAdmins SOFA.
//
// - Author:    AMJones <am@jonesiscoding.com>
// - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
// - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum VersionError: Error {
    case custom(String)
}

enum VersionType: String, EnumerableFlag {
    case model
    case device
    case mdm
    case org
    case current
    case installer
    case all
}

struct VersionsCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "versions",
        abstract: "Show eligible and available releases for macOS respective to this device, using JSON data from the MacAdmins SOFA feed."
    )
    
    @Flag(help: "Filter by the given elgibility types.")
    var type: [VersionType] = VersionType.allCases.filter { $0 != .installer }
    
    @Flag(name: .long, help: "Force evaluation parsing using the legacy profile models.")
    var legacy: Bool = false
    
    @Option(name: .long, help: "Version constraint")
    var version: String?
    
    @Argument(help: "Query to apply to the JSON from the SOFA feed.")
    var query: String = "."
    
    func run() async throws {
        let loader = SofaLoader()
        let url = SofaUrl.macOS.url
        
        do {
            let sofa = try await loader.loadSofa(from: url)
            
            guard let curRel = sofa.forVersion(compare: MacVersion.local) else {
                throw VersionError.custom("Could not determine current macOS version.")
            }
            
            let myQuery: String = self.query
           
            // Create Releases Object
            var releases: Releases = Releases(current: curRel)
            
            if let latestRel = sofa.latest() {
                releases.latest = latestRel
            }
            
            if self.type.contains(.model) {
                // Grab Model Release
                let tModel = MacModelIdentifier()
                if let modelRel = sofa.forModel(identifier: tModel) {
                    releases.model = modelRel
                }
            }
            
            // Grab Device Release
            if self.type.contains(.device) {
                let tDevice = MacDevice()
                if let devRel = sofa.forDevice(device: tDevice) {
                    releases.device = devRel
                }
            }
            
            // Grab MDM Release
            if self.type.contains(.mdm) {
                if let settings: SoftwareUpdateGlobalSettings = getSoftwareUpdateSettings() {
                    if let ddmRel = sofa.forSettings(settings: settings, compare: MacVersion.local) {
                        releases.mdm = ddmRel
                    }
                }
            }
        
            // Grab Org Release
            if self.type.contains(.org) {
                if let orgSettings: SoftwareUpdatePlan = getOrgSettings() {
                    if let range: SemanticVersionRange = orgSettings.targetOsVersionRange {
                        if let orgRel = sofa.forVersion(range: range) {
                            releases.org = orgRel
                        }
                    }
                }
            }
            
            // Grab Installer if Present
            if self.type.contains(.installer) {
                if let version: SemanticVersion = MacVersion.installer {
                    if let instRel = sofa.forVersion(compare: version) {
                        releases.installer = instRel
                    }
                }
            }
            
            // Final Output
            let final: ReleasesOutput = ReleasesOutput(available: releases, current: curRel)
            
            
            // Output JSON
            let jq: JQ = try JQ(obj: final, query: myQuery)
            let output = await jq.run()
            
            print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        } catch {
            print("Error loading sofa: \(error)")
        }
    }
    
    func getSoftwareUpdateSettings() -> SoftwareUpdateGlobalSettings? {
        if(self.legacy) {
            return try? SoftwareUpdateGlobalSettingsFactory.legacy.build()
        }
        
        return try? SoftwareUpdateGlobalSettingsFactory.auto.build()
    }
    
    func getOrgSettings() -> SoftwareUpdatePlan? {
        let org = OrgPreferencePath.softwareupdate
        if org.exists {
            return try? SoftwareUpdatePlan(fromOrgPlist: org.url)
        }
        
        return nil
    }
}
