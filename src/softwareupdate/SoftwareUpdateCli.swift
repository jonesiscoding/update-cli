//
//  SoftwareUpdateCli.swift
//  update-cli
//
//  Objects and utilities for interacting with macOS softwareupdate data.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2023-04 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

enum SoftwareUpdateAction: String, CaseIterable, Codable, EnumerableFlag {
    case restart = "restart"
    case halt = "halt"
    case recommended = "recommended"
    case all = "all"
    case config = "config"
    case bridge = "bridge"
    case none = "none"
}

enum SoftwareUpdateFields: String, CaseIterable, Codable {
    case title = "Title"
    case label = "Label"
    case size = "Size"
    case recommended = "Recommended"
    case action = "Action"
    case version = "Version"
}

struct SoftwareUpdate: UpdateProtocol, Codable, CustomStringConvertible {
    var Label: String
    var Version: String
    var Size: String
    var Title: String
    var Recommended: Bool
    var Config: Bool
    var Bridge: Bool
    var Action: SoftwareUpdateAction
    
    init(fromLine: String) throws {
        let entries: [String] = fromLine.trimmingCharacters(in: .punctuationCharacters).components(separatedBy: ", ")
        var dict:Dictionary<SoftwareUpdateFields,String> = [:]
        for entry: String in entries {
            let parts: [String] = entry.components(separatedBy: ": ")
            if let key: String = parts.first {
                if let value: String = parts.last {
                    for field: SoftwareUpdateFields in SoftwareUpdateFields.allCases {
                        if(key == field.rawValue) {
                            dict.updateValue(value, forKey: field)
                        }
                    }
                }
            }
        }
            
        self.Label = dict[SoftwareUpdateFields.label]!
        self.Version = dict[SoftwareUpdateFields.version]!
        self.Size = dict[SoftwareUpdateFields.size]!
        self.Title = dict[SoftwareUpdateFields.title]!
        
        var recBool: Bool = false
        if let rec: String = dict[SoftwareUpdateFields.recommended] {
            if(rec == "YES") {
                recBool = true
            }
        }
        self.Recommended = recBool
        
        let title = dict[SoftwareUpdateFields.title]!
        if title.contains("XProtect") || title.contains("MRTConfigData") || title.contains("Gatekeeper Compatibility Data") {
            self.Config = true
        } else {
            self.Config = false
        }
        
        var actionResolved: SoftwareUpdateAction = .none
        if let uAction: String = dict[SoftwareUpdateFields.action] {
            for action: SoftwareUpdateAction in SoftwareUpdateAction.allCases {
                if(action.rawValue == uAction) {
                    actionResolved = action
                }
            }
        }
        self.Action = actionResolved
        
        self.Bridge = false;
        if (self.Action == SoftwareUpdateAction.restart) {
            if (try BridgeOsHelper(version: self.Version).isBridgeOs()) {
                self.Bridge = true
                self.Action = SoftwareUpdateAction.halt
            }
        }
    }

    var description: String {
        let rec: String = self.Recommended ? "YES" : "NO"
        let config: String = self.Config ? "YES" : "NO"
        let bridge: String = self.Bridge ? "YES" : "NO"
        let parts: [String] = [
            "Label: \(self.Label)",
            "Title: \(self.Title)",
            "Version: \(self.Version)",
            "Size: \(self.Size)",
            "Recommended: \(rec)",
            "Config: \(config)",
            "BridgeOS: \(bridge)",
            "Action: \(self.Action.rawValue.capitalized)"
        ]

        return parts.joined(separator: ", ")
    }
    
    func getKey() -> String {
        return self.Label
    }
}

