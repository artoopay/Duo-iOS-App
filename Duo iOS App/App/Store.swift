import SwiftUI

struct Fixtures {
    static func load<T: Decodable & Sendable>(_ name: String) throws -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        let response = try makeDuoJSONDecoder().decode(DuoSuccess<T>.self, from: Data(contentsOf: url))
        guard response.success else { throw CocoaError(.fileReadCorruptFile) }
        return response.data
    }
    let contents: [CRMContentDTO]
    let contacts: [CRMContactDTO]
    let tiers: [CRMTierDTO]
    let gifts: [CRMGiftDTO]
    let claims: [CRMGiftClaimDTO]
    let templates: [CRMTemplateDTO]
    let summary: PatientPointSummaryDTO
    let ledger: [PatientPointEntryDTO]
    init() throws {
        contents = try Self.load("crm-contents")
        contacts = try Self.load("crm-contacts")
        tiers = try Self.load("crm-tiers")
        gifts = try Self.load("crm-gifts")
        claims = try Self.load("crm-gift-claims-after-claim")
        templates = try Self.load("crm-templates")
        summary = try Self.load("patient-point-summary")
        ledger = try Self.load("patient-point-entries")
    }
}
extension PortalRelationship {
    var label: String {
        switch self { case .selfProfile: "Saya"; case .child: "Anak"; case .parent: "Orang tua"; case .spouse: "Pasangan"; case .sibling: "Saudara"; case .other: "Lainnya" }
    }
}
extension PortalReservationStatus {
    var label: String {
        switch self {
        case .pending, .accepted(.waiting): "Menunggu konfirmasi"
        case .accepted(.confirmed): "Dikonfirmasi"
        case .rejected: "Ditolak"
        case .cancelled, .accepted(.cancelled): "Dibatalkan"
        case .expired: "Kedaluwarsa"
        case .accepted(.checkedIn): "Sudah check-in"
        }
    }
}
let jakarta = TimeZone(identifier: "Asia/Jakarta") ?? .gmt
func localDate(_ date: Date, _ pattern: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "id_ID")
    f.calendar = Calendar(identifier: .gregorian)
    f.timeZone = jakarta
    f.dateFormat = pattern
    return f.string(from: date)
}
func rupiah(_ n: Int) -> String { "Rp " + n.formatted(.number.locale(Locale(identifier: "id_ID"))) }
enum Page: Hashable { case branchSupport(String), member(UUID), appointment(UUID), browse, content(UUID), support, points, gifts, gift(UUID), ledger, claims, visit(UUID), invoice(UUID), inbox, notice(UUID), family, referral, privacy, branch(String) }
enum Sheet: String, Identifiable { case profiles, booking, signIn, link, add, popup; var id: Self { self } }
@MainActor @Observable final class Store {
    var data = try? Fixtures()
    var profiles = PortalDemo.account.profiles
    var selected = PortalDemo.dewi.id
    var signed = true
    var loyalty = true
    var company: String { loyalty ? "Senyum Sehat" : "Klinik Gigi Harmoni" }
    var profile: PortalProfile? { signed ? profiles.first { $0.id == selected } : nil }
    var linked: Bool { profile?.linkedPatientID != nil }
    var records = [PortalDemo.dewiAppointment, PortalDemo.rakaRequest]
    var notices = PortalDemo.inbox
    var now = PortalDemo.now
    var tab = 0
    var sheet: Sheet?
    var epoch = UUID()
    var scenario = "Family demo"
    var success = false
    var notes: [UUID:String] = [:]
    var birthDates: [UUID:Date] = [:]
    var accountEmail = "dewi@example.com"
    var maskedEmail: String { String(accountEmail.prefix(1)) + "•••@example.com" }
    var appointmentToOpen: UUID?
    var homeDestination: Page?
    var bookingClinic = PortalDemo.kemang.id
    var calendar: Calendar { var value = Calendar(identifier: .gregorian); value.timeZone = jakarta; return value }
    func slots(clinic: UUID, day: Date) -> [Date] {
        guard linked, loyalty, [PortalDemo.kemang.id, PortalDemo.bintaro.id].contains(clinic),
              (2...6).contains(calendar.component(.weekday, from: day)) else { return [] }
        let minutes = clinic == PortalDemo.kemang.id ? [690,900] : [540,630,810]
        return minutes.compactMap { calendar.date(bySettingHour: $0/60, minute: $0%60, second: 0, of: day) }.filter {
            $0 >= now.addingTimeInterval(7200) && $0 <= now.addingTimeInterval(30*86400)
        }
    }
    func occupied(_ slot: PortalSlot) -> Bool {
        records.contains { reservation in
            open(reservation) && reservation.slot.startsAt == slot.startsAt &&
            (reservation.profileID == selected || reservation.slot.clinicID == slot.clinicID)
        }
    }
    func submit(id: UUID, slot: PortalSlot, note: String) -> Bool {
        guard linked, upcoming.count < 3, !occupied(slot), !records.contains(where: { $0.id == id }),
              slot.doctorID == (slot.clinicID == PortalDemo.kemang.id ? PortalDemo.sari.id : PortalDemo.maya.id),
              slots(clinic: slot.clinicID, day: slot.startsAt).contains(slot.startsAt),
              !(scenario == "Slot conflict" && localDate(slot.startsAt,"HH.mm") == "15.00") else { return false }
        records.append(.init(id:id, profileID:selected, slot:slot, status:.pending))
        notes[id] = note
        success = true
        return true
    }
    var popupSeen = Set<String>()
    var unread: Int { signed ? notices.filter { $0.readAt == nil }.count : 0 }
    var own: [PortalReservation] { linked ? records.filter { $0.profileID == selected }.sorted { $0.slot.startsAt < $1.slot.startsAt } : [] }
    func open(_ r: PortalReservation) -> Bool {
        guard r.slot.startsAt > now else { return false }
        switch r.status { case .pending, .accepted(.waiting), .accepted(.confirmed): return true; default: return false }
    }
    var upcoming: [PortalReservation] { own.filter(open) }
    var isDewi: Bool { linked && profile?.linkedPatientID == data?.summary.patientId }
    var claimed: Bool { isDewi && scenario == "Claim recorded by clinic" }
    var lifetime: Int { isDewi ? data?.summary.totalEarned ?? 0 : (selected == PortalDemo.raka.id && linked ? 25 : 0) }
    var balance: Int { isDewi ? (data?.summary.balance ?? 0) - (claimed ? 150 : 0) : lifetime }
    var tier: String { data?.tiers.sorted { $0.minPoints > $1.minPoints }.first { $0.minPoints <= lifetime }?.name ?? "Dasar" }
    var visible: [CRMContentDTO] { loyalty ? (data?.contents ?? []).filter { $0.isActive && ($0.publishStart ?? .distantPast) <= now && now < ($0.publishEnd ?? .distantFuture) }.sorted { $0.sort < $1.sort } : [] }
    var visit: PortalVisit? { guard linked, scenario != "Empty history" else { return nil }; return [PortalDemo.dewiVisit,PortalDemo.rakaVisit].first { $0.profileID == selected } }
    var invoice: PortalInvoice? { guard visit != nil else { return nil }; return [PortalDemo.dewiInvoice,PortalDemo.rakaInvoice].first { $0.profileID == selected } }
    func choose(_ id: UUID) { selected = id; epoch = UUID(); sheet = nil; success = false }
    func reset(_ mode: String) {
        accountEmail = "dewi@example.com"; notes = [:]; birthDates = [:]; appointmentToOpen = nil; scenario = mode; now = PortalDemo.now; loyalty = mode != "Loyalty off"
        signed = mode != "Guest" && loyalty; profiles = loyalty ? PortalDemo.account.profiles : []
        records = loyalty ? [PortalDemo.dewiAppointment,PortalDemo.rakaRequest] : []
        notices = loyalty && mode != "Inbox empty" ? PortalDemo.inbox : []
        selected = ["Profile unlinked","Verification pending"].contains(mode) ? PortalDemo.sri.id : PortalDemo.dewi.id
        if mode == "Verification pending" { updateLink(.pendingClinicReview) }
        if mode == "Booking limit" {
            for day in [1,2] { records.append(.init(id: UUID(), profileID: selected, slot: .init(clinicID: PortalDemo.kemang.id, doctorID: PortalDemo.sari.id, startsAt: now.addingTimeInterval(Double(day)*86400)), status: .pending)) }
        }
        if claimed, let claim = data?.claims.first(where: { $0.patient.id == profile?.linkedPatientID }),
           let template = data?.templates.first(where: { $0.kind == .giftClaimed && $0.isEnabled }) {
            let values = ["{name}":"Dewi","{patient}":profile?.name ?? "", "{points}":String(claim.totalPoints), "{gift}":claim.gift.name]
            let body = values.reduce(template.body) { $0.replacingOccurrences(of:$1.key,with:$1.value) }
            notices.insert(.init(id:UUID(),profileID:selected,title:template.title,body:body,createdAt:now,readAt:nil,destination:.gift(claim.gift.id)),at:0)
        }
        sheet = nil; success = false; epoch = UUID(); tab = 0
    }
    func updateLink(_ link: PortalProfileLink) {
        guard let p = profile, let i = profiles.firstIndex(where: { $0.id == p.id }) else { return }
        profiles[i] = .init(id:p.id,name:p.name,relationship:p.relationship,link:link)
    }
    func change(_ id: UUID, _ status: PortalReservationStatus) {
        guard linked, let i = records.firstIndex(where: { $0.id == id && $0.profileID == selected }) else { return }
        let r = records[i]
        if case .cancelled = status, !r.canCancel(at: now) { return }
        records[i] = .init(id:id,profileID:selected,slot:r.slot,status:status)
    }
}
func branch(_ id: UUID) -> String { id == PortalDemo.kemang.id ? "Kemang" : "Bintaro" }
func doctor(_ id: UUID) -> String { id == PortalDemo.sari.id ? PortalDemo.sari.name : PortalDemo.maya.name }


func civilDate(_ raw: String) -> String {
    let parser = DateFormatter()
    parser.locale = Locale(identifier:"en_US_POSIX")
    parser.calendar = Calendar(identifier:.gregorian)
    parser.timeZone = jakarta
    parser.dateFormat = "yyyy-MM-dd"
    return parser.date(from:raw).map { localDate($0,"d MMM yyyy") } ?? raw
}
