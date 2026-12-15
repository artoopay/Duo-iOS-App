import SwiftUI
import Foundation

enum SenyumClinic: Int, CaseIterable, Hashable {
    case kemang, bintaro
    var id: UUID { self == .kemang ? PortalDemo.kemang.id : PortalDemo.bintaro.id }
    var doctorID: UUID { self == .kemang ? PortalDemo.sari.id : PortalDemo.maya.id }
    var name: String { branch(id) }
    var dentist: String { self == .kemang ? "drg. Sari Wijaya" : "drg. Maya Putri" }
    var portrait: String { self == .kemang ? "SariPortrait" : "MayaPortrait" }
    var other: Self { self == .kemang ? .bintaro : .kemang }
}

extension PortalSlot {
    var location: SenyumClinic { clinicID == PortalDemo.kemang.id ? .kemang : .bintaro }
    var hour: String { localDate(startsAt, "HH.mm") }
    var dayLabel: String { localDate(startsAt, "EEEE, d MMMM") }
    var day: Int { Int(localDate(startsAt, "d")) ?? 0 }
}

extension PortalProfile {
    var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

enum SenyumPage: Hashable {
    case family, notices, help, clinics, dentist(SenyumClinic), article(Int)
    case points, catalog, claims, product(Int), confirm(Int), redeemed(Int)
    case visit, bill, appointment(UUID), cancel(UUID)
    case choose, schedule, review, sent(UUID), limit

    var focused: Bool {
        switch self {
        case .product, .confirm, .redeemed, .cancel, .choose, .schedule, .review, .sent, .limit, .article: true
        default: false
        }
    }
}

struct SenyumDraft {
    var clinic: SenyumClinic
    var day: Int
    var slot: PortalSlot?
    var note = ""
    var id = UUID()
}

@MainActor @Observable final class SenyumSession {
    static let demo = "dewi@example.com"
    private var accounts: [String: SenyumAccount] = [demo: SenyumAccount()]
    private(set) var active: SenyumAccount?

    func contains(_ email: String) -> Bool { accounts[email] != nil }

    func enter(_ email: String, registration: String?, preference: SenyumClinic) {
        if let name = registration, accounts[email] == nil {
            accounts[email] = SenyumAccount(email: email, name: name, preference: preference)
        }
        guard let account = accounts[email], let first = account.store.profiles.first else { return }
        account.select(first)
        active = account
    }

    func logout() { active = nil }
}

/// One in-memory account owns one reservation store. Only the sample account has family fixtures.
@MainActor @Observable final class SenyumAccount {
    let store = Store()
    let preference: SenyumClinic
    let hasHistory: Bool
    private var wallets: [UUID: DuoRewards] = [:]
    private var unreadProfiles = Set<UUID>()
    var tab = 0
    var paths = Array(repeating: [SenyumPage](), count: 5)
    var past = false
    var calendarDay: Int?
    var category = "Semua"
    var draft = SenyumDraft(clinic: .kemang, day: 16)
    var submitError = false
    static let dates = [16, 17, 18, 21, 22]

    init(email: String = SenyumSession.demo, name: String? = nil, preference: SenyumClinic = .kemang) {
        self.preference = preference
        hasHistory = name == nil
        store.accountEmail = email
        store.now = Self.date(15)
        store.notices = []
        store.records = []
        if let name {
            let profile = PortalProfile(id: UUID(), name: name, relationship: .selfProfile,
                                        link: .linked(patientID: UUID(), mrCode: "DEMO"))
            store.profiles = [profile]
            store.selected = profile.id
            wallets[profile.id] = DuoRewards(points: 0)
        } else {
            let dewi = PortalProfile(id: PortalDemo.dewi.id, name: "Dewi Kartika",
                                     relationship: .selfProfile, link: PortalDemo.dewi.link)
            let raka = PortalDemo.raka
            store.profiles = [dewi, raka]
            store.selected = dewi.id
            wallets[dewi.id] = DuoRewards(points: 1250)
            wallets[raka.id] = DuoRewards(points: 350)
            unreadProfiles = [dewi.id, raka.id]
            if let first = slots(.kemang, 17).first, let second = slots(.bintaro, 18).dropFirst().first {
                store.records = [
                    PortalReservation(id: UUID(), profileID: dewi.id, slot: first, status: .accepted(.confirmed)),
                    PortalReservation(id: UUID(), profileID: raka.id, slot: second, status: .pending)
                ]
            }
        }
    }

    static func date(_ day: Int) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = jakarta
        return cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 8))!
    }

    var person: PortalProfile { store.profile ?? store.profiles[0] }
    var rewards: DuoRewards {
        guard let wallet = wallets[person.id] else { preconditionFailure("Profile has no wallet") }
        return wallet
    }
    var clinics: [SenyumClinic] { [preference, preference.other] }
    var unread: Bool { unreadProfiles.contains(person.id) }
    var cancelled: [PortalReservation] {
        store.own.filter {
            switch $0.status {
            case .cancelled, .accepted(.cancelled): true
            default: false
            }
        }
    }
    var pastClinic: SenyumClinic { person.id == PortalDemo.raka.id ? .bintaro : .kemang }

    func select(_ profile: PortalProfile) {
        guard wallets[profile.id] != nil, store.profiles.contains(where: { $0.id == profile.id }) else { return }
        store.choose(profile.id)
        draft = SenyumDraft(clinic: preference, day: 16)
        go(0)
    }

    func go(_ index: Int) {
        paths = Array(repeating: [], count: 5)
        past = false
        calendarDay = nil
        tab = index
    }

    func show(_ page: SenyumPage) {
        if page == .notices { unreadProfiles.remove(person.id) }
        if [.points, .catalog, .claims].contains(page), let index = paths[tab].firstIndex(of: page) {
            paths[tab] = Array(paths[tab].prefix(index + 1))
            return
        }
        if page == .catalog { category = "Semua" }
        paths[tab].append(page)
    }

    func back() { if !paths[tab].isEmpty { paths[tab].removeLast() } }

    func begin(_ clinic: SenyumClinic? = nil, day: Int? = nil) {
        guard store.upcoming.count < 3 else { show(.limit); return }
        submitError = false
        draft = SenyumDraft(clinic: clinic ?? preference, day: day ?? 16)
        show(day == nil ? .choose : .schedule)
    }

    func closeBooking() {
        while let last = paths[tab].last, [.choose, .schedule, .review].contains(last) { back() }
    }

    func slots(_ clinic: SenyumClinic, _ day: Int) -> [PortalSlot] {
        guard Self.dates.contains(day) else { return [] }
        return store.slots(clinic: clinic.id, day: Self.date(day)).map {
            PortalSlot(clinicID: clinic.id, doctorID: clinic.doctorID, startsAt: $0)
        }
    }

    func submit() {
        guard let slot = draft.slot, slots(draft.clinic, draft.day).contains(slot),
              store.submit(id: draft.id, slot: slot, note: String(draft.note.prefix(240))) else {
            submitError = true
            return
        }
        unreadProfiles.insert(person.id)
        go(1)
        show(.sent(draft.id))
    }

    func redeem(_ gift: DuoGift) {
        guard rewards.redeem(gift) else { return }
        category = "Semua"
        show(.catalog)
        show(.redeemed(gift.id))
    }
}
