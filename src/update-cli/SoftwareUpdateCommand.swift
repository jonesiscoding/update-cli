//
//  SoftwareUpdateCommand.swift
//  update-cli
//
//  Displays formatted JSON representing the macOS updates available from the 'softwareupdate' command.
//
// - Author:    AMJones <am@jonesiscoding.com>
// - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
// - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//
//

import Foundation
import ArgumentParser

enum SoftwareUpdateError: Error {
    case custom(String)
}

enum UpdateType: String, EnumerableFlag {
    case restart = "restart"
    case halt = "halt"
    case recommended = "recommended"
    case all = "all"
    case config = "config"
    case bridge = "bridge"
    case none = "none"
}

struct SoftwareUpdateCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "softwareupdate",
        abstract: "Show pending macOS updates available from the 'softwareupdate' command"
    )
    
    @Flag(help: "Update Type")
    var type: [SoftwareUpdateAction] = SoftwareUpdateAction.allCases
    
    @Flag(help: "Display only the update count")
    var count: Bool = false
      
    @Argument(help: "Query to apply to the JSON result")
    var query: String = "."
    
    func getCache(cache: DataCache, file: String) -> [SoftwareUpdate]? {
        if cache.isFresh(filename: file) {
            return cache.read([SoftwareUpdate].self, filename: file)
        }
        
        return nil
    }
    
    func getNew(cache: DataCache, file: String) -> [SoftwareUpdate]? {
        let loader: SoftwareUpdateLoader = SoftwareUpdateLoader()
        guard let raw: String = try? loader.pull() else {
            return nil
        }
        
        guard let updates: [SoftwareUpdate] = loader.parse([SoftwareUpdate].self, output: raw) else {
            return nil
        }
        
        cache.save(updates, filename: file)
        
        return updates
    }
    
    func run() async throws {
        var myQuery: String = self.query
        let file = "softwareupdate.json"
        let bundle = "com.deviscoding.update-cli"
        let cache = DataCache(appName: bundle, maxAgeInSeconds: 60 * 60)
        let updates: [SoftwareUpdate] = self.getCache(cache: cache, file: file) ?? self.getNew(cache: cache, file: file) ?? []
        
        var filtered: [SoftwareUpdate] = []
        if self.type.contains(SoftwareUpdateAction.all) {
            filtered = updates
        } else {
            for update: SoftwareUpdate in updates {
                if self.type.contains(SoftwareUpdateAction.recommended) {
                    if(update.Recommended && !update.Config) {
                        filtered.append(update)
                    }
                } else if(self.type.contains(SoftwareUpdateAction.config)) {
                    if(update.Config) {
                        filtered.append(update)
                    }
                } else if(self.type.contains(SoftwareUpdateAction.bridge)) {
                    if(update.Bridge) {
                        filtered.append(update)
                    }
                } else if(self.type.contains(update.Action)) {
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
