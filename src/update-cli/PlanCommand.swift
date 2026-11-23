//
//  PlanCommand.swift
//  update-cli
//
//  Outputs formatted JSON representing an organization's software update plan for macOS.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum PlanError: Error {
    case custom(String)
}

struct PlanCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "plan",
        abstract: "Displays an organizational software update plan for macOS, based on a managed configuration profile."
    )
    
    @Flag(help: "Enforcement Plan Type (deferral|enforce|notify")
    var type: EnforcementAction = EnforcementAction.enforce
    
    @Flag(name: .long, help: "Force evaluation parsing using the legacy profile models.")
    var legacy: Bool = false
    
    @Option(name: .shortAndLong, help: "Filter by the given version or version range.")
    var target: SemanticVersionRange?
      
    @Argument(help: "Query to apply to the JSON result")
    var query: String = "."
    
    func getSoftwareUpdateGlobalSettings() -> SoftwareUpdateGlobalSettings? {
        if self.legacy {
            return try? SoftwareUpdateGlobalSettingsFactory.legacy.build()
        }
        
        return try? SoftwareUpdateGlobalSettingsFactory.auto.build()
    }
    
    func getEnforcement(sofa: Sofa, plan: SoftwareUpdatePlan, current: MacOsRelease, target: SemanticVersionRange?) throws -> SoftwareUpdateEnforcementSpecific? {
        var iSofa: Sofa = sofa
        
        if let settings = getSoftwareUpdateGlobalSettings() {
            iSofa.filterBySettings(settings: settings, compare: current.productVersion)
        }
        
        if let model = try? MacModelIdentifier.detect() {
            iSofa.filterByModel(model)
        }
        
        if let device = try? MacDevice.detect() {
            iSofa.filterByDevice(device: device)
        }
        
        if let range = target ?? plan.targetOsVersionRange {
            iSofa.filterByVersion(version: range)
        }
        
        guard let release: MacOsRelease = sofa.latest() else {
            throw PlanError.custom("Error loading release data from SOFA")
        }
        
        if(release.productVersion > current.productVersion) {
            // URL
            var detailsUrl: URL?
            if !release.securityInfo.isEmpty {
                if let base = plan.infoUrl, let secInfoId = release.securityInfo.components(separatedBy: "/").last {
                    detailsUrl = base.appending(path: secInfoId)
                } else {
                    detailsUrl = URL(string: release.securityInfo)
                }
            }
            
            // Target Release Date
            var releaseDate: Date = release.releaseDate.date
            if let supercededBy = current.supercededBy {
                if supercededBy.productVersion.major == current.productVersion.major {
                    releaseDate = supercededBy.releaseDate.date
                }
            }
            
            // Target Enforcement Date
            let targetDate: Date = plan.targetLocalDateTime(self.type, target: release, dateOverride: releaseDate)
       
            // Target Version
            return SoftwareUpdateEnforcementSpecific(date: targetDate, version: release.productVersion, build: release.build, url: detailsUrl)
        }
        
        return nil
    }
    
    func run() async throws {
        let myQuery: String = self.query
        
        let loader = SofaLoader()
        let url = SofaUrl.macOS.url
            
        guard let sofa = try? await loader.loadSofa(from: url) else {
            throw PlanError.custom("Cannot load data from SOFA")
        }
        
        let plan: SoftwareUpdatePlan = try SoftwareUpdatePlan(fromOrgPlist: OrgPreferencePath.softwareupdate.url)
        
        guard let current: MacOsRelease = sofa.forVersion(compare: MacVersion.local) else {
            throw PlanError.custom("Cannot load current release from SOFA")
        }
        
        var declarations: [SoftwareUpdateEnforcementSpecific] = []
        if let enforcement = try! getEnforcement(sofa: sofa, plan: plan, current: current, target: self.target) {
            if enforcement.targetOSVersion.major > current.productVersion.major {
                if let supercededBy = current.supercededBy {
                    if supercededBy.productVersion.major == current.productVersion.major {
                        if let minorEnforcement = try! getEnforcement(sofa: sofa, plan: plan, current: current, target: SemanticVersionRange(from: "^\(current.productVersion.major).0")) {
                            declarations.append(minorEnforcement)
                        }
                    }
                }
            }
            
            declarations.append(enforcement)
            
            do {
                // Output JSON
                let jq: JQ = try JQ(obj: declarations, query: myQuery)
                let output = await jq.run()
                
                print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
            } catch {
                print("Error loading sofa: \(error)")
            }
        } else {
            print("{}")
        }
    }
}
