//
//  SettingsCommand.swift
//  update-cli
//
//  Outputs formatted JSON representing the SoftwareUpdateGlobalSettings in macOS.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser


enum SoftwareUpdateSettingsError: Error {
    case custom(String)
}

struct SettingsCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "settings",
        abstract: "Displays macOS SoftwareUpdateGlobalSettings as JSON."
    )
    
    @Option(name: .shortAndLong, help: "Explicit path to a DDM or legacy applicationaccess plist file.")
    var path: String?
    
    @Option(name: .long, help: "Explicit path to the legacy managed com.apple.softwareupdate plist.")
    var managedSuPath: String?
    
    @Option(name: .long, help: "Explicit path to the legacy unmanaged local com.apple.softwareupdate preference plist.")
    var unmanagedSuPath: String?
    
    @Flag(name: .long, help: "Force evaluation parsing using the legacy profile models.")
    var legacy: Bool = false
    
    func getSoftwareUpdateSettings() -> SoftwareUpdateGlobalSettings? {
        if(self.legacy) {
            return try? SoftwareUpdateGlobalSettingsFactory.legacy.build()
        }
        
        if let myPath = self.path {
            return try? SoftwareUpdateGlobalSettingsFactory.custom(myPath).build()
        }
        
        return try? SoftwareUpdateGlobalSettingsFactory.auto.build()
    }
    
    mutating func run() async throws {
        guard let settings: SoftwareUpdateGlobalSettings = getSoftwareUpdateSettings() else {
            throw SoftwareUpdateSettingsError.custom("Could not load SoftwareUpdateGlobalSettings")
        }
        
        do {
            // Output JSON
            let jq: JQ = try JQ(obj: settings, query: ".")
            let output = await jq.run()
            
            print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        } catch {
            print("Error Displaying SofwareUpdateGlobalSettings: \(error)")
        }
    }
}
