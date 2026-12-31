import EventKit
import Foundation

struct Agenda: Encodable {
    struct Row: Encodable {
        var time: String
        var title: String
    }

    var status: String
    var events: [Row] = []
    var total = 0
}

@main
struct SketchyBarAgenda {
    static func main() async throws {
        let agenda = await load(requestAccess: CommandLine.arguments.contains("--request-access"))
        FileHandle.standardOutput.write(try JSONEncoder().encode(agenda))
    }

    static func load(requestAccess: Bool) async -> Agenda {
        let store = EKEventStore()
        let status = EKEventStore.authorizationStatus(for: .event)
        if status != .fullAccess {
            guard requestAccess, status == .notDetermined || status == .writeOnly else {
                return Agenda(status: "permission")
            }
            do {
                guard try await store.requestFullAccessToEvents() else {
                    return Agenda(status: "permission")
                }
            } catch {
                return Agenda(status: "permission")
            }
        }

        guard let today = Calendar.current.dateInterval(of: .day, for: Date()) else {
            return Agenda(status: "unavailable")
        }
        let predicate = store.predicateForEvents(withStart: today.start, end: today.end, calendars: nil)
        let events = store.events(matching: predicate).filter { event in
            event.status != .canceled && event.attendees?.contains { attendee in
                attendee.isCurrentUser && attendee.participantStatus == .declined
            } != true
        }.sorted { lhs, rhs in
            if lhs.isAllDay != rhs.isAllDay { return lhs.isAllDay }
            return lhs.startDate < rhs.startDate
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let rows = events.prefix(8).map { event in
            let time: String
            if event.isAllDay {
                time = "All day"
            } else if event.startDate < today.start {
                time = "Ongoing"
            } else {
                time = formatter.string(from: event.startDate)
            }
            let title = (event.title ?? "Untitled event").split(whereSeparator: \.isNewline).joined(separator: " ")
            let shortened = title.count > 34 ? String(title.prefix(33)) + "…" : title
            return Agenda.Row(time: time, title: shortened.isEmpty ? "Untitled event" : shortened)
        }
        return Agenda(status: "ok", events: rows, total: events.count)
    }
}
