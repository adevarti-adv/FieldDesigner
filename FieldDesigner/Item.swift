//
//  Item.swift
//  FieldDesigner
//
//  Created by Antonio De Varti on 30/12/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
