import SwiftUI
import Foundation

struct SenyumProfile: View {
    @Environment(SenyumAccount.self) private var a
    let logout: () -> Void
    var body: some View {
        SenyumScreen {
            HStack {
                Text("Akun").font(.largeTitle.bold())
                Spacer()
                Button("Keluar", action: logout).font(.subheadline.bold())
            }
            VStack(spacing: 12) {
                SenyumAvatar(size: 82)
                Text(a.person.name).font(.title2.bold())
                Text(a.store.accountEmail).font(.subheadline).foregroundStyle(.secondary)
                HStack {
                    stat("Poin", a.rewards.balance) { a.show(.points) }
                    Divider()
                    stat("Janji", a.store.upcoming.count) { a.go(1) }
                    Divider()
                    stat("Profil", a.store.profiles.count) { a.show(.family) }
                }.padding(.vertical, 12).background(SenyumStyle.surface, in: .rect(cornerRadius: 22))
            }.padding(18).background(LinearGradient(colors: [.blue.opacity(0.19), .blue.opacity(0.06)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 30))
            Text("Ruang saya").font(.title2.bold())
            LazyVGrid(columns: SenyumStyle.pair, spacing: 12) {
                tile("person.2", "Keluarga", "Pilih profil", .family)
                tile("gift", "Hadiah", "\(a.rewards.saved.count) tersimpan", .catalog)
                tile("bell", "Notifikasi", a.unread ? "1 baru" : "Sudah dibaca", .notices)
                tile("message", "Hubungi klinik", "Jam layanan", .help)
            }
            Text("Akun demo · Data tersimpan selama aplikasi terbuka.").font(.footnote).foregroundStyle(.secondary)
        }
    }
    private func stat(_ title: String, _ value: Int, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack {
                Text(value.formatted(.number.locale(Locale(identifier: "id_ID")))).font(.title3.bold())
                Text(title).font(.caption)
            }.frame(maxWidth: .infinity)
        }
    }
    private func tile(_ symbol: String, _ title: String, _ hint: String, _ route: SenyumPage) -> some View {
        Button { a.show(route) } label: {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: symbol).font(.title2).foregroundStyle(.tint)
                    .frame(width: 44, height: 44).background(.blue.opacity(0.09), in: Circle())
                Text(title).font(.headline).minimumScaleFactor(0.8).lineLimit(1)
                Text(hint).font(.footnote).foregroundStyle(.secondary)
            }.senyumCard()
        }.buttonStyle(.plain)
    }
}

struct SenyumFamily: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            SenyumMessage(icon: "person.2", title: "Siapa yang berkunjung?",
                          subtitle: "Jadwal, poin, dan hadiah mengikuti profil yang dipilih.")
            LazyVGrid(columns: SenyumStyle.pair) {
                ForEach(a.store.profiles) { profile in
                    let chosen = profile.id == a.person.id
                    Button { a.select(profile) } label: {
                        VStack(spacing: 10) {
                            Text(profile.initials).font(.title2.bold()).foregroundStyle(.tint)
                                .frame(width: 72, height: 72).background(.blue.opacity(0.13), in: Circle())
                            Text(profile.name).font(.headline).multilineTextAlignment(.center)
                            Text(profile.relationship.label).font(.subheadline).foregroundStyle(.secondary)
                            Label("Aktif", systemImage: "checkmark.circle").foregroundStyle(.tint)
                                .font(.caption.bold()).opacity(chosen ? 1 : 0).accessibilityHidden(!chosen)
                        }.frame(maxWidth: .infinity).senyumCard(14)
                            .overlay(RoundedRectangle(cornerRadius: 24).stroke(chosen ? SenyumStyle.blue : .clear, lineWidth: 2))
                    }.buttonStyle(.plain)
                }
            }
        }.navigationTitle("Keluarga")
    }
}

struct SenyumNotices: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            if a.store.upcoming.isEmpty { ContentUnavailableView("Tidak ada notifikasi.", systemImage: "bell") }
            ForEach(a.store.upcoming) { record in
                Button { a.show(.appointment(record.id)) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(record.slot.dayLabel, systemImage: "circle.fill").font(.footnote).foregroundStyle(.tint)
                        VStack(alignment: .leading, spacing: 9) {
                            SenyumStatus(record: record)
                            Text(record.slot.location.dentist).font(.headline)
                            Text(record.slot.hour + " WIB · " + record.slot.location.name).font(.subheadline)
                        }.senyumCard()
                    }
                }.buttonStyle(.plain)
            }
        }.navigationTitle("Notifikasi")
    }
}

struct SenyumHelp: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            VStack(alignment: .leading, spacing: 13) {
                Label("Senyum Sehat", systemImage: "message")
                Text("09.00 – 17.00 WIB").font(.title.bold())
                Text("Senin–Jumat · Akhir pekan tutup").font(.subheadline)
            }.senyumHero()
            ForEach(SenyumClinic.allCases, id: \.self) { clinic in
                Button { a.show(.dentist(clinic)) } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(clinic.name, systemImage: "mappin").font(.title3.bold())
                        HStack {
                            SenyumDoctorRow(clinic: clinic, large: true)
                            Image(systemName: "arrow.right").foregroundStyle(.tint)
                        }
                    }.senyumCard()
                }.buttonStyle(.plain)
            }
            Text("Telepon dan pesan dinonaktifkan dalam demo.").font(.footnote).foregroundStyle(.secondary)
        }.navigationTitle("Hubungi klinik")
    }
}

struct SenyumHistory: View {
    @Environment(SenyumAccount.self) private var a
    @State private var bills = false
    var body: some View {
        SenyumScreen {
            SenyumHeading(title: "Riwayat")
            Picker("Riwayat", selection: $bills) {
                Text("Kunjungan").tag(false)
                Text("Tagihan").tag(true)
            }.pickerStyle(.segmented)
            if bills {
                if a.hasHistory {
                    Button { a.show(.bill) } label: {
                        VStack(alignment: .leading, spacing: 13) {
                            HStack {
                                Text("20 November 2026")
                                Spacer()
                                Label("Lunas", systemImage: "checkmark.circle").foregroundStyle(.green)
                            }.font(.subheadline)
                            Text("Rp250.000").font(.largeTitle.bold())
                            HStack { Text("Pemeriksaan gigi"); Spacer(); Image(systemName: "chevron.right") }
                        }.senyumCard(22)
                    }.buttonStyle(.plain)
                } else { ContentUnavailableView("Belum ada tagihan.", systemImage: "receipt") }
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    Label("Catatan kunjungan", systemImage: "clock.arrow.circlepath")
                    Text(a.hasHistory ? "1 kunjungan selesai" : "0 kunjungan selesai").font(.title.bold())
                    Text(a.person.name)
                }.senyumHero()
                Text("Perjalanan perawatan").font(.title2.bold())
                if a.hasHistory { SenyumPastRow() }
                else { ContentUnavailableView("Kunjungan yang selesai akan muncul di sini.", systemImage: "clock") }
                if !a.cancelled.isEmpty {
                    Button("Lihat \(a.cancelled.count) janji dibatalkan") {
                        a.go(1)
                        a.past = true
                    }
                }
            }
        }.onChange(of: a.tab) { _, _ in bills = false }
    }
}

struct SenyumPastRow: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        Button { a.show(.visit) } label: {
            VStack(alignment: .leading, spacing: 10) {
                Label("20 November 2026", systemImage: "circle.fill").font(.footnote).foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 14) {
                    Text("Pemeriksaan gigi").font(.headline)
                    HStack { SenyumDoctorRow(clinic: a.pastClinic); Image(systemName: "chevron.right") }
                }.senyumCard()
            }
        }.buttonStyle(.plain)
    }
}

struct SenyumPastDetail: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            SenyumPortrait(clinic: a.pastClinic)
            Text("Pemeriksaan gigi").font(.title2.bold())
            VStack(spacing: 16) {
                LabeledContent("Pasien", value: a.person.name)
                LabeledContent("Tanggal", value: "20 November 2026")
                LabeledContent("Status", value: "Selesai")
            }.senyumCard()
            SenyumAction("Lihat tagihan") { a.show(.bill) }
        }.navigationTitle("Detail kunjungan")
    }
}

struct SenyumBill: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            VStack(spacing: 20) {
                Image(systemName: "receipt").font(.largeTitle).foregroundStyle(.tint)
                Text("Senyum Sehat · " + a.pastClinic.name)
                Text("Rp250.000").font(.largeTitle.bold())
                Label("Lunas", systemImage: "checkmark.circle").foregroundStyle(.green)
                Divider()
                LabeledContent("Pasien", value: a.person.name)
                LabeledContent("Tanggal", value: "20 November 2026")
                LabeledContent("Pemeriksaan gigi", value: "Rp250.000")
                Divider()
                LabeledContent("Total dibayar", value: "Rp250.000").font(.headline)
            }.senyumCard(22)
        }.navigationTitle("Detail tagihan")
    }
}
