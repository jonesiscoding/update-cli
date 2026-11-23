//
//  MdmClient.swift
//  update-cli
//
//  Represents the mdmclient ShowOSUpdates data  for macOS devices.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2023-04 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

enum MdmClientActions: String, CaseIterable {
    case config = "config"
    case critical = "critical"
    case firmware = "firmware"
    case major = "major"
    case minor = "minor"
    case all = "all"
    case later = "later"
    case restart = "restart"
}

class MdmClientUpdate: UpdateProtocol, Codable, CustomStringConvertible {
    var AllowsInstallLater: Bool
    var Build: String
    var DownloadSize: Int
    var DeferredUntil: String?
    var HumanReadableName: String
    var HumanReadableNameLocale: String
    var InstallSize: Int
    var IsConfigDataUpdate: Bool
    var IsCritical: Bool
    var IsFirmwareUpdate: Bool
    var IsMajorOSUpdate: Bool
    var IsSecurityResponse: Bool
    var MetadataURL: String?
    var ProductKey: String
    var RequiresBootstrapToken: Bool
    var RestartRequired: Bool
    var SupplementalBuildVersion: String?
    var SupplementalOSVersionExtra: String?
    var Version: String
    
    init(fromDictionary: Dictionary<String,String>) {
        
        // Defaults for Boolean
        self.AllowsInstallLater = false
        self.IsConfigDataUpdate = false
        self.IsFirmwareUpdate = false
        self.IsMajorOSUpdate = false
        self.RestartRequired = false
        self.IsCritical = false
        self.IsSecurityResponse = false
        self.RequiresBootstrapToken = false
        
        // Defaults fro Int
        self.InstallSize = 0
        self.DownloadSize = 0
        
        // Set Boolean if applicable
        if let valStr = fromDictionary["AllowsInstallLater"] {
            self.AllowsInstallLater = valStr.boolean
        }
        
        if let valStr = fromDictionary["IsConfigDataUpdate"] {
            self.IsConfigDataUpdate = valStr.boolean
        }

        if let valStr = fromDictionary["IsFirmwareUpdate"] {
            self.IsFirmwareUpdate = valStr.boolean
        }

        if let valStr = fromDictionary["IsMajorOSUpdate"] {
            self.IsMajorOSUpdate = valStr.boolean
        }

        if let valStr = fromDictionary["RestartRequired"] {
            self.RestartRequired = valStr.boolean
        }

        if let valStr = fromDictionary["IsCritical"] {
            self.IsCritical = valStr.boolean
        }
        
        if let valStr = fromDictionary["IsSecurityResponse"] {
            self.IsSecurityResponse = valStr.boolean
        }

        if let valStr = fromDictionary["RequiresBootstrapToken"] {
            self.RequiresBootstrapToken = valStr.boolean
        }
        
        // Set String as applicable
        self.Version = fromDictionary["Version"] ?? ""
        self.HumanReadableName = fromDictionary["HumanReadableName"] ?? ""
        self.Build = fromDictionary["Build"] ?? ""
        self.DeferredUntil = fromDictionary["DeferredUntil"]
        self.HumanReadableNameLocale = fromDictionary["HumanReadableNameLocale"] ?? ""
        self.MetadataURL = fromDictionary["MetadataURL"]
        self.ProductKey = fromDictionary["ProductKey"] ?? ""
        self.SupplementalBuildVersion = fromDictionary["SupplementalBuildVersion"]
        self.SupplementalOSVersionExtra = fromDictionary["SupplementalOSVersionExtra"]
        
        // Set Int as Applicable
        if let valStr = fromDictionary["DownloadSize"] {
            self.DownloadSize = Int(valStr) ?? 0
        }
        
        if let valStr = fromDictionary["InstallSize"] {
            self.InstallSize = Int(valStr) ?? 0
        }
    }
    
    var description: String {
        let buildStr = self.Build.isEmpty ? "None" : self.Build
        let parts: [String] = [
            "AllowsInstallLater: \(self.AllowsInstallLater.string)",
            "Build: \(buildStr)",
            "DeferredUntil: \(self.DeferredUntil ?? "")",
            "DownloadSize: \(String(self.DownloadSize))",
            "HumanReadableName: \(self.HumanReadableName)",
            "HumanReadableNameLocale: \(self.HumanReadableNameLocale)",
            "InstallSize: \(String(self.InstallSize))",
            "IsConfigDataUpdate: \(self.IsConfigDataUpdate.string)",
            "IsCritical: \(self.IsCritical.string)",
            "IsFirmwareUpdate: \(self.IsFirmwareUpdate.string)",
            "IsMajorOSUpdate: \(self.IsMajorOSUpdate.string)",
            "IsSecurityResponse: \(self.IsSecurityResponse.string)",
            "MetadataURL: \(self.MetadataURL ?? "None")",
            "ProductKey: \(self.ProductKey)",
            "RequiresBootstrapToken: \(self.RequiresBootstrapToken.string)",
            "RestartRequired: \(self.RestartRequired.string)",
            "SupplementalBuildVersion: \(self.SupplementalBuildVersion ?? "None")",
            "SupplementalOSVersionExtra: \(self.SupplementalOSVersionExtra ?? "None")",
            "Version: \(self.Version)"
        ]
        
        return parts.joined(separator: ", ")
    }
    
    func getKey() -> String {
        return "\(self.HumanReadableName) \(self.Version)-\(self.Build)"
    }
}

