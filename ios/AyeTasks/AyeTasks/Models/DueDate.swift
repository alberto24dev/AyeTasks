//
//  DueDate.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

enum DueDate: Codable, Equatable {
    case none
    case exact(date: Date)
    case scoped(scope: DateScope, referenceDate: Date?)
    case recurring(interval: RecurrenceInterval, startDate: Date, endDate: Date?, offsetConfig: [String: AnyCodable]?)
    
    enum DateScope: String, Codable {
        case day = "DAY"
        case week = "WEEK"
        case month = "MONTH"
    }
    
    enum RecurrenceInterval: String, Codable {
        case daily = "DAILY"
        case weekly = "WEEKLY"
        case biweekly = "BIWEEKLY"
        case monthly = "MONTHLY"
        case quarterly = "QUARTERLY"
        case yearly = "YEARLY"
    }
    
    // MARK: - Codable Implementation
    
    private enum CodingKeys: String, CodingKey {
        case type
        case date
        case scope
        case referenceDate
        case interval
        case startDate
        case endDate
        case offsetConfig
    }
    
    private enum DueDateType: String, Codable {
        case none
        case exact
        case scoped
        case recurring
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(DueDateType.self, forKey: .type)
        
        switch type {
        case .none:
            self = .none
            
        case .exact:
            let date = try container.decode(Date.self, forKey: .date)
            self = .exact(date: date)
            
        case .scoped:
            let scope = try container.decode(DateScope.self, forKey: .scope)
            let referenceDate = try container.decodeIfPresent(Date.self, forKey: .referenceDate)
            self = .scoped(scope: scope, referenceDate: referenceDate)
            
        case .recurring:
            let interval = try container.decode(RecurrenceInterval.self, forKey: .interval)
            
            // Try camelCase first (convertFromSnakeCase should map start_date -> startDate)
            var startDate: Date? = try container.decodeIfPresent(Date.self, forKey: .startDate)
            let endDate: Date? = try container.decodeIfPresent(Date.self, forKey: .endDate)
            
            let offsetConfig = try container.decodeIfPresent([String: AnyCodable].self, forKey: .offsetConfig)
            
            // If startDate is still nil, try a raw container that keeps snake_case keys
            if startDate == nil {
                let rawContainer = try decoder.container(keyedBy: SnakeCodingKey.self)
                if let key = SnakeCodingKey("start_date"),
                   let rawDate = try rawContainer.decodeIfPresent(Date.self, forKey: key) {
                    startDate = rawDate
                }
            }

            guard let finalStartDate = startDate else {
                throw DecodingError.keyNotFound(CodingKeys.startDate, 
                    DecodingError.Context(codingPath: decoder.codingPath, 
                    debugDescription: "startDate not found in recurring date"))
            }
            
            self = .recurring(interval: interval, startDate: finalStartDate, endDate: endDate, offsetConfig: offsetConfig)
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case .none:
            try container.encode(DueDateType.none, forKey: .type)
            
        case .exact(let date):
            try container.encode(DueDateType.exact, forKey: .type)
            try container.encode(date, forKey: .date)
            
        case .scoped(let scope, let referenceDate):
            try container.encode(DueDateType.scoped, forKey: .type)
            try container.encode(scope, forKey: .scope)
            try container.encodeIfPresent(referenceDate, forKey: .referenceDate)
            
        case .recurring(let interval, let startDate, let endDate, let offsetConfig):
            try container.encode(DueDateType.recurring, forKey: .type)
            try container.encode(interval, forKey: .interval)
            try container.encode(startDate, forKey: .startDate)
            try container.encodeIfPresent(endDate, forKey: .endDate)
            try container.encodeIfPresent(offsetConfig, forKey: .offsetConfig)
        }
    }
}

// MARK: - AnyCodable Helper

struct AnyCodable: Codable, Equatable {
    let value: Any
    
    init<T>(_ value: T) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        do {
            value = try container.decode(Int.self)
        } catch {
            do {
                value = try container.decode(Double.self)
            } catch {
                do {
                    value = try container.decode(String.self)
                } catch {
                    do {
                        value = try container.decode(Bool.self)
                    } catch {
                        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported type")
                    }
                }
            }
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        if let intValue = value as? Int {
            try container.encode(intValue)
        } else if let doubleValue = value as? Double {
            try container.encode(doubleValue)
        } else if let stringValue = value as? String {
            try container.encode(stringValue)
        } else if let boolValue = value as? Bool {
            try container.encode(boolValue)
        } else {
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: [], debugDescription: "Unsupported type"))
        }
    }
    
    static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        String(describing: lhs.value) == String(describing: rhs.value)
    }
}

// MARK: - Snake case helper

private struct SnakeCodingKey: CodingKey {
    var stringValue: String
    var intValue: Int?
    init?(_ string: String) {
        self.stringValue = string
    }
    init?(stringValue: String) {
        self.stringValue = stringValue
    }
    init?(intValue: Int) {
        self.intValue = intValue
        self.stringValue = "\(intValue)"
    }
}


