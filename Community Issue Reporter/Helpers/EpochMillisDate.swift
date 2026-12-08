//
//  EpochMillisDate.swift
//  Community Issue Reporter
//
//  Encodes dates as Unix epoch milliseconds, which is what the backend stores,
//  regardless of the encoder's dateEncodingStrategy (ServiceClient and the local
//  cache use plain JSONEncoder, whose default is seconds since 2001).
//
//  Decoding accepts epoch milliseconds, epoch seconds or ISO-8601 strings, so the
//  same value round-trips through the API and through the local cache.
//

import Foundation

nonisolated enum EpochMillisCoding {
    
    static func decode(from container: SingleValueDecodingContainer) throws -> Date {
        if let number = try? container.decode(Double.self) {
            /// Values above 1e11 can only be milliseconds (1e11 seconds is year 5138).
            return number > 100_000_000_000
                ? Date(timeIntervalSince1970: number / 1000.0)
                : Date(timeIntervalSince1970: number)
        }
        
        let value = try container.decode(String.self)
        if let date = try? Date(value, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) {
            return date
        }
        if let date = try? Date(value, strategy: .iso8601) {
            return date
        }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Invalid date: \(value)"
        )
    }
    
    static func millis(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000.0).rounded())
    }
}

/// A required date encoded as epoch milliseconds.
@propertyWrapper
nonisolated struct EpochMillis: Codable, Hashable, Sendable {
    var wrappedValue: Date
    
    init(wrappedValue: Date) {
        self.wrappedValue = wrappedValue
    }
    
    init(from decoder: Decoder) throws {
        wrappedValue = try EpochMillisCoding.decode(from: decoder.singleValueContainer())
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(EpochMillisCoding.millis(wrappedValue))
    }
}

/// An optional date encoded as epoch milliseconds (null when absent).
@propertyWrapper
nonisolated struct OptionalEpochMillis: Codable, Hashable, Sendable {
    var wrappedValue: Date?
    
    init(wrappedValue: Date?) {
        self.wrappedValue = wrappedValue
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        wrappedValue = container.decodeNil() ? nil : try EpochMillisCoding.decode(from: container)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let date = wrappedValue {
            try container.encode(EpochMillisCoding.millis(date))
        } else {
            try container.encodeNil()
        }
    }
}

extension KeyedDecodingContainer {
    /// Lets a missing key decode as `nil` instead of failing with `keyNotFound`.
    nonisolated func decode(_ type: OptionalEpochMillis.Type, forKey key: Key) throws -> OptionalEpochMillis {
        try decodeIfPresent(type, forKey: key) ?? OptionalEpochMillis(wrappedValue: nil)
    }
}
