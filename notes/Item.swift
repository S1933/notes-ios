//
//  Item.swift
//  notes
//
//  Created by Jean-Philippe Deis Nuel on 16/01/2026.
//

import Foundation
import SwiftData

@Model
final class Note {
    var title: String
    var content: String
    var timestamp: Date
    @Relationship(deleteRule: .cascade) var items: [ChecklistItem] = []
    
    init(title: String = "", content: String = "", timestamp: Date = Date()) {
        self.title = title
        self.content = content
        self.timestamp = timestamp
    }
}

@Model
final class ChecklistItem {
    var uuid: UUID
    var content: String
    var isChecked: Bool
    var isCheckbox: Bool = true
    var timestamp: Date
    
    init(content: String = "", isChecked: Bool = false, isCheckbox: Bool = true) {
        self.uuid = UUID()
        self.content = content
        self.isChecked = isChecked
        self.isCheckbox = isCheckbox
        self.timestamp = Date()
    }
}