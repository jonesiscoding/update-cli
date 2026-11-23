//
//  EnforcementCommand.swift
//  update-cli
//
//  Displays normalized enforcement settings for macOS software updates.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum EnforcementError: Error {
    case custom(String)
}

struct EnforcementCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "enforcement",
        abstract: "Displays macOS Software Update Declarations as JSON."
    )
    
    @Option(name: .shortAndLong, help: "Bundle name for legacy softwareupdate enforcement settings.")
    var bundleName: String?
    
    @Flag(name: .long, help: "Force evaluation parsing using the legacy profile models.")
    var legacy: Bool = false
    
    func getMacOsVersion() -> SemanticVersion? {
        return SemanticVersion(from: ProcessInfo.processInfo.operatingSystemVersionString)
    }
    
    mutating func run() async throws {
        guard let version = getMacOsVersion() else {
            throw EnforcementError.custom("Could not determine macOS version.")
        }
        
        let ddm = DDMPreferencePath.softwareupdate
        if version.major < 26 || !ddm.exists {
            print(String("{}"))
        } else {
            guard let rawData = try? Data(contentsOf: ddm.url) else {
                throw SoftwareUpdateSettingsError.custom("Could not load the contents of \(ddm.path)")
            }
            
            guard let parsedPlist = try? PropertyListDecoder().decode(SoftwareUpdateDDMStatePersistence.self, from: rawData) else {
                throw SoftwareUpdateSettingsError.custom("Could not decode the contents of \(ddm.path)")
            }
            
            let settings = parsedPlist.policyFields.declarations
            do {
                // Output JSON
                let jq: JQ = try JQ(obj: settings, query: "[.[]]")
                let output = await jq.run()
                
                print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
            } catch {
                print("Error loading sofa: \(error)")
            }
        }
    }
}
