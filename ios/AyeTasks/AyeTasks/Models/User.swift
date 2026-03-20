//
//  User.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

struct User: Codable, Identifiable {
    let id: String
    let email: String
    var fullName: String?
    let isActive: Bool
    let createdAt: Date
    let updatedAt: Date
}
