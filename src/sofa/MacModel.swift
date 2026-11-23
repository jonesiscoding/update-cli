//
//  MacModel.swift
//  update-cli
//
//  Objects representing macOS models and their associated identifiers.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

struct SupportedModels: Codable {
    let models: [MacModel]
    
    enum CodingKeys: String, CodingKey {
        case models = "SupportedModels"
    }
}

struct MacModel: Codable {
    let model: String
    let url: String
    let identifiers: [String: String]
    
    enum CodingKeys: String, CodingKey {
        case model = "Model"
        case url = "URL"
        case identifiers = "Identifiers"
    }
    
    /// Filters identifiers by exact match of the identifier string
    /// - Parameter exactMatch: The exact string to match against identifier keys
    /// - Returns: A dictionary of matching identifiers and their descriptions
    func filterIdentifiers(byExactMatch exactMatch: String) -> [String: String] {
        return identifiers.filter { identifier, _ in
            identifier == exactMatch
        }
    }
    
    /// Finds the first identifier that matches a partial string
    /// - Parameter partialMatch: The string to search for within identifier keys
    /// - Returns: The matching identifier and description, or nil if none found
    func findIdentifier(byPartialMatch partialMatch: String) -> (identifier: String, description: String)? {
        for (identifier, description) in identifiers {
            if identifier.contains(partialMatch) {
                return (identifier, description)
            }
        }
        return nil
    }
}
