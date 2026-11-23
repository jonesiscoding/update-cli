//
//  PlanCommand.swift
//  update-cli
//
//  Various protocols and types for handling software update data.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

//enum UpdateError: Error {
//    case decoderError(error: String)
//    case writeError(error: String)
//    case osError(error: String)
//}

protocol UpdateProtocol {
    func getKey() -> String
}

protocol UpdateParser {
    func parse(file: String) -> [UpdateProtocol]
}

protocol UpdateLoader {
    func parse<T: Codable>(_ type: T.Type, fileUrl: URL) -> T?
    func parse<T: Codable>(_ type: T.Type, output: String) -> T?
    func pull() throws -> String
}
