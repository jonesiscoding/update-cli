//
//  SofaCommand.swift
//  update-cli
//
//  Outputs formatted JSON from the MacAdmins SOFA feed, filtered by the specified criteria.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

struct SofaCommand: AsyncParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "feed",
        abstract: "Show elgible and available macOS update versions."
    )
    
    @Flag(name: .shortAndLong, help: "Use the local host Mac's hardware identifier.")
    var local: Bool = false
    
    @Option(name: .shortAndLong,help: "Filter by the given model name.")
    var model: MacModelIdentifier?
    
    @Option(name: .shortAndLong, help: "Filter by the given device name.")
    var device: MacDevice?
    
    @Option(name: .shortAndLong, help: "Filter by the given version or version range.")
    var eq: SemanticVersionRange?
    
    @Option(name: .shortAndLong, help: "Include only versions greater than or equal to the given version.")
    var gte: String?
    
    @Option(name: .long, help: "Include only versions greater than the given version.")
    var gt: String?
    
    @Option(name: .long, help: "Include only versions less than or equal to the given version.")
    var lte: String?
    
    @Option(name: .long, help: "Include only versions less than the given version.")
    var lt: String?
    
    @Option(name: .long, help: "Include only versions with a release date before X days ago.")
    var age: Int?
    
    @Flag(name: .long, help: "Display only the latest version, after filtering")
    var latest: Bool = false
    
    @Option(name: .long, help: "Display only the next version to the version given, after filtering.")
    var next: String?
    
    @Option(name: .shortAndLong, help: "The OS platform feed to fetch (macos, ios).")
    var platform: SofaUrl = .macOS
    
    @Argument(help: "Query to apply to the JSON from the SOFA feed.")
    var query: String = "."
    
    mutating func validate() throws {
        let count = ([eq, gt, gte, lt, lte, next] as [Any?]).compactMap { $0 }.count
        if count > 1 {
            throw ValidationError("Each version filtering option is mutually exclusive.")
        }
    }
    
    func run() async throws {
        let loader = SofaLoader()
        let url = self.platform.url
        var myDevice: MacDevice?
        var myModel: MacModelIdentifier?
        var myVer: SemanticVersionRange?
        var myQuery: String = self.query
        
        if(self.eq != nil) {
            myVer = self.eq
        } else if let myVerStr = self.gte {
            myVer = SemanticVersionRange(from: ">= \(myVerStr)")
        } else if let myVerStr = self.gt {
            myVer = SemanticVersionRange(from: "> \(myVerStr)")
        } else if let myVerStr = self.lte {
            myVer = SemanticVersionRange(from: "<= \(myVerStr)")
        } else if let myVerStr = self.lt {
            myVer = SemanticVersionRange(from: "< \(myVerStr)")
        }
        
        if(self.local && self.platform == .macOS) {
            myDevice = MacDevice()
            myModel = MacModelIdentifier()
        } else {
            if (self.device != nil) { myDevice = self.device }
            if (self.model != nil)  {  myModel = self.model }
        }
        
        do {
            var sofa = try await loader.loadSofa(from: url)
            
            if (self.model != nil) {
                sofa.filterByModel(myModel?.model ?? "")
            }
            
            if(self.device != nil) {
                sofa.filterByDevice(device: myDevice?.device ?? "")
            }
            
            if let tVer: SemanticVersionRange = myVer {
                sofa.filterByVersion(version: tVer)
            }
            
            if let tAge: Int = self.age {
                sofa.filterByAge(days: tAge)
            }
            
            if let tNext: String = self.next {
                if let tVer: SemanticVersionRange = SemanticVersionRange(from: "> \(tNext)") {
                    sofa.filterByVersion(version: tVer)
                }
                
                if myQuery == "." {
                    myQuery = ".OSVersions | last | .SecurityReleases | last"
                } else {
                    myQuery = ".OSVersions | last | .SecurityReleases | last | \(myQuery)"
                }
            } else if self.latest {
                if myQuery == "." {
                    myQuery = ".OSVersions[0].SecurityReleases[0]"
                } else {
                    myQuery = ".OSVersions[0].SecurityReleases[0]\(myQuery)"
                }
            }
            
            let jq: JQ = try JQ(obj: sofa, query: myQuery)
            let output = await jq.run()
            
            print(output?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        } catch {
            print("Error loading sofa: \(error)")
        }
    }
}
