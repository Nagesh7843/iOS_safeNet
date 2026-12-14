import Foundation
import SwiftData

@Model
final class DomainRuleEntity {
    @Attribute(.unique) var id: UUID
    var domain: String
    var categoryRaw: String
    var isEnabled: Bool
    var isBuiltIn: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        domain: String,
        categoryRaw: String,
        isEnabled: Bool = true,
        isBuiltIn: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.domain = domain
        self.categoryRaw = categoryRaw
        self.isEnabled = isEnabled
        self.isBuiltIn = isBuiltIn
        self.createdAt = createdAt
    }

    var asDomainModel: DomainRule {
        DomainRule(
            id: id,
            domain: domain,
            category: BlockCategory(rawValue: categoryRaw) ?? .adult,
            isEnabled: isEnabled,
            isBuiltIn: isBuiltIn,
            createdAt: createdAt
        )
    }
}

@Model
final class AllowlistEntryEntity {
    @Attribute(.unique) var id: UUID
    var domain: String
    var note: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        domain: String,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.domain = domain
        self.note = note
        self.createdAt = createdAt
    }

    var asDomainModel: AllowlistEntry {
        AllowlistEntry(
            id: id,
            domain: domain,
            note: note,
            createdAt: createdAt
        )
    }
}

@Model
final class ActivityEventEntity {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var kindRaw: String
    var title: String
    var detail: String
    var source: String

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        kindRaw: String,
        title: String,
        detail: String,
        source: String = "App"
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kindRaw = kindRaw
        self.title = title
        self.detail = detail
        self.source = source
    }

    var asDomainModel: ActivityEventRecord {
        ActivityEventRecord(
            id: id,
            timestamp: timestamp,
            kind: ActivityEventKind(rawValue: kindRaw) ?? .protectionActivated,
            title: title,
            detail: detail,
            source: source
        )
    }
}
