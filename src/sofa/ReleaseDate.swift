//
//  ReleaseDate.swift
//  update-cli
//
//  Represents a ReleaseDate in the MacAdmins SOFA feed with convenience conversion functions.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

struct ReleaseDate: Codable {
    let date: Date
    
    init(_ date: Date) {
        self.date = date
    }
    
    // MARK: - Age property
    var age: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: date, to: Date())
        return days.day ?? 0
    }
     
     init(from decoder: Decoder) throws {
         let container = try decoder.singleValueContainer()
         let dateString = try container.decode(String.self)
         
         let formatter = ISO8601DateFormatter()
         if let date = formatter.date(from: dateString) {
             self.date = date
         } else {
             let fallbackFormatter = DateFormatter()
             fallbackFormatter.locale = Locale(identifier: "en_US_POSIX")
             fallbackFormatter.dateFormat = "yyyy-MM-dd"
             
             if let date = fallbackFormatter.date(from: dateString) {
                 self.date = date
             } else {
                 fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
                 if let date = fallbackFormatter.date(from: dateString) {
                     self.date = date
                 } else {
                     throw DecodingError.dataCorrupted(
                         DecodingError.Context(
                             codingPath: decoder.codingPath,
                             debugDescription: "Unable to parse date string: \(dateString)"
                         )
                     )
                 }
             }
         }
     }
     
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: date))
    }
}
