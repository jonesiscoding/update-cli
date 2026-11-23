//
//  MdmClientCommand.swift
//  update-cli
//
//  Displays normalized JSON output from the 'mdmclient AvailableOsUpdates' command
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser


extension MdmClientActions: ExpressibleByArgument, EnumerableFlag {
    static var allRaw: [String] {
        var raw: [String] = []
        for item in self.allCases {
            raw.append(item.rawValue)
        }
        
        return raw
    }
}

enum MdmClientError: Error {
    case custom(String)
}

struct MdmClientAvailableOsUpdatesCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "mdmclient",
        abstract: "Show pending macOS updates listed by the 'mdmclient AvailableOsUpdates' command"
    )
    
    @Flag(help: "Update Type")
    var type: [MdmClientActions] = MdmClientActions.allCases
    
    @Flag(help: "Display only the update count")
    var count: Bool = false
      
    @Argument(help: "Query to apply to the JSON result")
    var query: String = "."
    
    func getCache(cache: DataCache, file: String) -> [MdmClientUpdate]? {
        if cache.isFresh(filename: file) {
            return cache.read([MdmClientUpdate].self, filename: file)
        }
        
        return nil
    }
    
    func getNew(cache: DataCache, file: String) -> [MdmClientUpdate]? {
        let loader: MdmClientLoader = MdmClientLoader()
        guard let raw: String = try? loader.pull() else {
            return nil
        }
        
        guard let updates: [MdmClientUpdate] = loader.parse([MdmClientUpdate].self, output: raw) else {
            return nil
        }
        
        cache.save(updates, filename: file)
        
        return updates
    }
    
    func run() async throws {
        var myQuery: String = self.query
        let file = "mdmclient.availableosupdates.json"
        let bundle = "com.deviscoding.update-cli"
        let cache = DataCache(appName: bundle, maxAgeInSeconds: 60 * 60)
        let updates: [MdmClientUpdate] = self.getCache(cache: cache, file: file) ?? self.getNew(cache: cache, file: file) ?? []
        
        var filtered: [MdmClientUpdate] = []
        if self.type.contains(MdmClientActions.all) {
            filtered = updates
        } else {
            for update: MdmClientUpdate in updates {
                if(update.AllowsInstallLater && self.type.contains(MdmClientActions.later)) {
                    filtered.append(update)
                } else if(update.IsConfigDataUpdate && self.type.contains(MdmClientActions.config)) {
                    filtered.append(update)
                } else if(update.IsCritical && self.type.contains(MdmClientActions.critical)) {
                    filtered.append(update)
                } else if(update.IsFirmwareUpdate && self.type.contains(MdmClientActions.firmware)) {
                    filtered.append(update)
                } else if(update.IsMajorOSUpdate && self.type.contains(MdmClientActions.major)) {
                    filtered.append(update)
                } else if(update.RestartRequired && self.type.contains(MdmClientActions.restart)) {
                    filtered.append(update)
                }
                    
            }
        }
        
        if self.count {
            myQuery = ". | length"
        }

        
        do {
            // Output JSON
            let jq: JQ = try JQ(obj: filtered, query: myQuery)
            let output = await jq.run()
            
            print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        } catch {
            print("Error loading sofa: \(error)")
        }
    }
}
