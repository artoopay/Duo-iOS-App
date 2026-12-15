import SwiftUI
import Foundation

struct ContentView: View {
    var body: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-DuoScenarios") {
            ScenarioGallery()
        } else {
            SenyumEntry()
        }
        #else
        SenyumEntry()
        #endif
    }
}

// Keep the CRM scenarios available for development without changing the patient flow.
struct ScenarioGallery: View {
    @State var store = Store()
    var body: some View {
        @Bindable var s = store
        TabView(selection: $s.tab) {
            Tab("Beranda", systemImage: "house", value: 0) { Root(index: 0) }
            Tab("Janji", systemImage: "calendar", value: 1) { Root(index: 1) }
            if s.loyalty { Tab("Poin", systemImage: "gift", value: 2) { Root(index: 2) } }
            Tab("Riwayat", systemImage: "clock", value: 3) { Root(index: 3) }
            Tab("Akun", systemImage: "person.crop.circle", value: 4) { Root(index: 4) }
        }
        .id(s.epoch)
        .sheet(item: $s.sheet) { item in
            NavigationStack {
                switch item {
                case .booking: Booking(clinic: s.bookingClinic)
                case .profiles: Profiles()
                case .signIn: SignIn()
                case .add, .link: Identity(add: item == .add)
                case .popup:
                    Deck {
                        Heading(title: "Informasi jam layanan", context: s.company)
                        Text("Senin–Jumat · 09.00–17.00 WIB")
                        Button("Lihat cabang") {
                            s.sheet = nil
                            s.homeDestination = .browse
                            s.tab = 0
                        }
                    }.toolbar { Button("Tutup") { s.sheet = nil } }
                }
            }.presentationDetents(item == .profiles ? [.medium, .large] : [.large])
        }
        .environment(store).environment(\.locale, Locale(identifier: "id_ID")).environment(
            \.timeZone, jakarta
        ).tint(Color("Lagoon"))
    }
}
struct Root: View {
    @Environment(Store.self) var s
    let index: Int
    @State private var path: [Page] = []
    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if s.scenario == "Failed load" || s.data == nil {
                    ContentUnavailableView {
                        Label("Gagal memuat data", systemImage: "wifi.exclamationmark")
                    } actions: {
                        Button("Coba lagi") {
                            s.data = try? Fixtures()
                            s.scenario = "Family demo"
                        }
                    }
                } else {
                    switch index {
                    case 0: Home()
                    case 1: Appointments()
                    case 2: Points()
                    case 3: History()
                    default: Account()
                    }
                }
            }.onChange(of: s.homeDestination, initial: true) {
                if index == 0, let page = s.homeDestination {
                    path = [page]
                    s.homeDestination = nil
                }
            }.onChange(of: s.appointmentToOpen, initial: true) {
                if index == 1, let id = s.appointmentToOpen {
                    path = [.appointment(id)]
                    s.appointmentToOpen = nil
                }
            }.onChange(of: s.success) {
                if index == 1 && s.success { path.removeAll() }
            }.navigationDestination(for: Page.self) { page in Detail(page: page) }
        }
    }
}
struct ProfileButton: View {
    @Environment(Store.self) var s
    var body: some View {
        if let p = s.profile {
            Button {
                s.sheet = .profiles
            } label: {
                HStack {
                    Text(p.name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined())
                        .font(.headline).lineLimit(1).minimumScaleFactor(0.6).frame(width: 44, height: 44)
                        .foregroundStyle(ClinicStyle.ink).background(ClinicStyle.mint, in: .circle)
                    VStack(alignment: .leading) {
                        Text(p.name).font(.headline)
                        Text(p.relationship.label).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }.frame(minHeight: 44).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityLabel("Pilih profil, " + p.name + ", " + p.relationship.label)
        }
    }
}
struct Profiles: View {
    @Environment(Store.self) var s
    var body: some View {
        List(s.profiles) { p in
            Button {
                s.choose(p.id)
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(p.name)
                        Text(p.relationship.label).font(.caption)
                    }
                    Spacer()
                    if s.selected == p.id { Image(systemName: "checkmark") }
                }
            }
        }.navigationTitle("Pilih profil").toolbar { Button("Tutup") { s.sheet = nil } }
    }
}
struct Gate: View {
    @Environment(Store.self) var s
    var body: some View {
        if case .pendingClinicReview = s.profile?.link {
            VStack(alignment: .leading) {
                Text("Menunggu verifikasi klinik")
                RouteRow(title: "Hubungi klinik", icon: "message", page: .support)
            }
        } else {
            Button {
                s.sheet = s.signed ? .link : .signIn
            } label: {
                Text(s.signed ? "Hubungkan data pasien" : "Masuk untuk melanjutkan").primaryAction()
            }.buttonStyle(ClinicPress())
        }
    }
}
struct BookButton: View {
    @Environment(Store.self) private var store
    var clinic = PortalDemo.kemang.id
    var body: some View {
        Button {
            store.bookingClinic = clinic
            store.success = false
            store.sheet = .booking
        } label: {
            Label("Buat janji", systemImage: "calendar.badge.plus").primaryAction()
        }.buttonStyle(ClinicPress())
    }
}
struct Status: View {
    let value: String
    private var icon: String {
        switch value {
        case "Dikonfirmasi", "Sudah check-in", "Lunas": "checkmark.circle.fill"
        case "Ditolak", "Dibatalkan", "Kedaluwarsa": "xmark.circle"
        default: "clock"
        }
    }
    var body: some View {
        Label(value, systemImage: icon).font(.subheadline.weight(.semibold))
    }
}
#Preview("Duo") { ContentView() }
#Preview("CRM · Beranda") { ScenarioGallery() }

@MainActor private func sample(_ scenario: String, tab: Int = 0) -> ScenarioGallery {
    let store = Store()
    store.reset(scenario)
    store.tab = tab
    return ScenarioGallery(store: store)
}
#Preview("Tamu") { sample("Guest") }
#Preview("Poin") { sample("Family demo", tab: 2) }
#Preview("Pemulihan") { sample("Failed load") }

#Preview("Gelap") { ScenarioGallery().preferredColorScheme(.dark) }
#Preview("Teks besar") { ScenarioGallery().environment(\.dynamicTypeSize, .accessibility2) }
#Preview("Janji") { sample("Family demo", tab: 1) }
#Preview("Riwayat") { sample("Family demo", tab: 3) }
#Preview("Akun") { sample("Family demo", tab: 4) }
