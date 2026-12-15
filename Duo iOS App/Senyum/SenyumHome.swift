import SwiftUI
import Foundation

struct SenyumHome: View {
    @Environment(SenyumAccount.self) private var a
    private var next: PortalReservation? { a.store.upcoming.first }
    var body: some View {
        SenyumScreen {
            HStack(spacing: 9) {
                SenyumAvatar(size: 51)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Halo, " + String(a.person.name.split(separator: " ").first ?? ""))
                        .font(.title2.bold()).lineLimit(1).minimumScaleFactor(0.75)
                    Text("Senyum Sehat · " + (next?.slot.location ?? a.preference).name)
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                SenyumCircle(symbol: "magnifyingglass", title: "Cari dokter") { a.show(.clinics) }
                SenyumCircle(symbol: "bell", title: a.unread ? "Notifikasi baru" : "Notifikasi") { a.show(.notices) }
                    .overlay(alignment: .topTrailing) {
                        if a.unread { Circle().fill(.red).frame(width: 7, height: 7).padding(8).allowsHitTesting(false) }
                    }
            }
            SenyumTicket(record: next)
            HStack {
                Text("Layanan").font(.title2.bold())
                Spacer()
                Button { a.show(.points) } label: {
                    HStack { Text(a.rewards.balance.duoPoints); Image(systemName: "chevron.right") }
                        .font(.subheadline.weight(.semibold))
                }
            }
            HStack(alignment: .top, spacing: 3) {
                shortcut("Buat janji", "plus", true) { a.begin() }
                shortcut("Klinik", "stethoscope") { a.show(.clinics) }
                shortcut("Keluarga", "person.2") { a.show(.family) }
                shortcut("Hadiah", "gift") { a.show(.catalog) }
                shortcut("Hubungi", "message") { a.show(.help) }
            }
            Button { a.show(.article(0)) } label: { DuoBanner() }.buttonStyle(.plain)
            HStack {
                Text("Dokter kami").font(.title2.bold())
                Spacer()
                Button("Lihat semua") { a.show(.clinics) }.font(.subheadline.bold())
            }
            ForEach(a.clinics, id: \.self) { clinic in
                Button { a.show(.dentist(clinic)) } label: {
                    HStack {
                        SenyumDoctorRow(clinic: clinic, large: true)
                        Image(systemName: "arrow.right").foregroundStyle(.tint)
                            .frame(width: 42, height: 42).background(.blue.opacity(0.1), in: Circle())
                    }.senyumCard(12)
                }.buttonStyle(.plain)
            }
        }
    }

    private func shortcut(_ title: String, _ symbol: String, _ primary: Bool = false,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol).font(.title3).frame(width: 50, height: 50)
                    .foregroundStyle(primary ? Color.white : SenyumStyle.accent)
                    .background(primary ? SenyumStyle.blue : SenyumStyle.surface, in: Circle())
                Text(title).font(.caption).lineLimit(1).minimumScaleFactor(0.72)
            }.frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }
}

struct SenyumStatus: View {
    let record: PortalReservation
    var body: some View {
        let label = record.status.label
        let ok = label == "Dikonfirmasi"
        Label(ok ? label : label == "Menunggu konfirmasi" ? "Menunggu" : label,
              systemImage: ok ? "checkmark.circle" : label == "Dibatalkan" ? "xmark.circle" : "clock")
            .font(.caption.bold()).foregroundStyle(ok ? Color.green : SenyumStyle.accent)
    }
}

private struct SenyumTicket: View {
    @Environment(SenyumAccount.self) private var a
    let record: PortalReservation?
    private var clinic: SenyumClinic { record?.slot.location ?? a.preference }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let record {
                    Button { a.show(.appointment(record.id)) } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Janji berikutnya ›").font(.subheadline)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(clinic.dentist).font(.title3.bold())
                                Text(clinic.name + " · Dokter gigi umum").font(.caption)
                            }
                            HStack(spacing: 6) {
                                Image(systemName: "clock")
                                Text(record.slot.hour).font(.title.bold())
                                Text("WIB").font(.footnote.bold())
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(a.hasHistory ? "Belum ada janji mendatang" : "Atur kunjungan pertamamu").font(.title2.bold())
                        Text("Pilih jadwal dengan " + clinic.dentist + " di " + clinic.name + ".").font(.subheadline)
                        Button { a.begin() } label: {
                            Label("Buat janji", systemImage: "plus").font(.subheadline.bold())
                                .padding(12).foregroundStyle(SenyumStyle.blue).background(.white, in: Capsule())
                        }
                    }
                }
            }.padding(20).padding(.trailing, 109).frame(maxWidth: .infinity, minHeight: 174, alignment: .leading)
                .foregroundStyle(.white).buttonStyle(.plain)
                .background(alignment: .trailing) {
                    Image(clinic.portrait).resizable().scaledToFill().frame(width: 161, height: 208, alignment: .top)
                        .clipped().mask(LinearGradient(colors: [.clear, .white, .white, .white], startPoint: .leading, endPoint: .trailing))
                        .accessibilityHidden(true)
                }
            if let record { week(record).padding([.horizontal, .bottom], 8) }
        }.background(SenyumStyle.gradient, in: .rect(cornerRadius: 30))
            .clipShape(.rect(cornerRadius: 30))
    }

    private func week(_ visit: PortalReservation) -> some View {
        let start = visit.slot.day >= 21 ? 21 : 14
        return VStack(spacing: 11) {
            HStack {
                Text(visit.slot.dayLabel).font(.subheadline.bold())
                Spacer()
                SenyumStatus(record: visit)
            }
            HStack(spacing: 2) {
                ForEach(0..<7, id: \.self) { i in
                    let day = start + i
                    let active = day == visit.slot.day
                    Button {
                        if active { a.show(.appointment(visit.id)) } else { a.begin(clinic, day: day) }
                    } label: {
                        VStack(spacing: 4) {
                            Text(["Sen","Sel","Rab","Kam","Jum","Sab","Min"][i]).font(.caption)
                            Text(String(day)).font(.headline)
                        }.frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(active ? Color.white : Color.primary)
                            .background(active ? SenyumStyle.blue : Color.clear, in: Capsule())
                    }.buttonStyle(.plain).disabled(!SenyumAccount.dates.contains(day))
                        .opacity(SenyumAccount.dates.contains(day) ? 1 : 0.4)
                }
            }
        }.padding(13).background(SenyumStyle.surface.opacity(0.86), in: .rect(cornerRadius: 24))
    }
}

struct SenyumDoctorRow: View {
    let clinic: SenyumClinic
    var large = false
    var body: some View {
        HStack(spacing: 12) {
            Image(clinic.portrait).resizable().scaledToFill()
                .frame(width: large ? 70 : 52, height: large ? 72 : 52)
                .clipShape(.rect(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 3) {
                Text(clinic.dentist).font(.headline)
                if large { Text("Dokter gigi umum").font(.subheadline) }
                Text(clinic.name).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

struct SenyumDoctorGrid: View {
    @Environment(SenyumAccount.self) private var a
    var query = ""
    var selecting = false
    var body: some View {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let results = a.clinics.filter { term.isEmpty || ($0.name + " " + $0.dentist).localizedCaseInsensitiveContains(term) }
        if results.isEmpty {
            ContentUnavailableView("Dokter atau klinik tidak ditemukan.", systemImage: "magnifyingglass")
        }
        LazyVGrid(columns: SenyumStyle.pair, spacing: 12) {
            ForEach(results, id: \.self) { clinic in
                let chosen = selecting && clinic == a.draft.clinic
                Button {
                    if selecting {
                        if a.draft.clinic != clinic {
                            a.draft.clinic = clinic
                            a.draft.slot = nil
                        }
                    } else { a.show(.dentist(clinic)) }
                } label: {
                    VStack(spacing: 10) {
                        Color.clear.frame(height: 143).overlay {
                            Image(clinic.portrait).resizable().scaledToFill()
                        }.clipShape(.rect(cornerRadius: 18))
                        Text(clinic.dentist).font(.subheadline.bold()).minimumScaleFactor(0.75).lineLimit(1)
                        Text(clinic.name).font(.caption).foregroundStyle(.secondary)
                        Text(selecting ? (chosen ? "Terpilih" : "Pilih dokter") : "Lihat profil")
                            .font(.footnote.bold()).frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(.white).background(SenyumStyle.blue, in: Capsule())
                    }.senyumCard(10).overlay(RoundedRectangle(cornerRadius: 24).stroke(chosen ? SenyumStyle.blue : .clear, lineWidth: 2))
                }.buttonStyle(.plain)
            }
        }
    }
}

struct SenyumDirectory: View {
    @Environment(SenyumAccount.self) private var a
    @State private var query = ""
    var body: some View {
        SenyumScreen {
            HStack {
                Image(systemName: "magnifyingglass")
                TextField("Cari dokter atau klinik", text: $query).autocorrectionDisabled()
                if !query.isEmpty { Button("Hapus") { query = "" } }
            }.senyumCard()
            Text("Dokter kami").font(.title2.bold())
            SenyumDoctorGrid(query: query)
            Text("Jam layanan").font(.title2.bold())
            Button { a.show(.help) } label: {
                HStack { Text("Senin–Jumat"); Spacer(); Text("09.00–17.00 WIB"); Image(systemName: "arrow.right") }
                    .font(.subheadline).senyumCard()
            }
        }.navigationTitle("Klinik & dokter")
    }
}

struct SenyumPortrait: View {
    let clinic: SenyumClinic
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(clinic.dentist.replacingOccurrences(of: "drg. ", with: "drg.\n")).font(.title.bold())
                Text("Dokter gigi umum").font(.footnote)
                Label(clinic.name, systemImage: "mappin").font(.subheadline.bold())
            }.padding(.leading, 18)
            Spacer(minLength: 0)
            Color.clear.frame(width: 145, height: 225).overlay {
                Image(clinic.portrait).resizable().scaledToFill()
            }.clipped()
        }.background(.blue.opacity(0.11)).clipShape(.rect(cornerRadius: 27))
    }
}

struct SenyumDentist: View {
    @Environment(SenyumAccount.self) private var a
    let clinic: SenyumClinic
    var body: some View {
        SenyumScreen {
            SenyumPortrait(clinic: clinic)
            Text("Jadwal praktik").font(.title2.bold())
            VStack(spacing: 16) {
                LabeledContent("Klinik", value: "Senyum Sehat " + clinic.name)
                LabeledContent("Hari", value: "Senin–Jumat")
                LabeledContent("Jam buka", value: "09.00–17.00 WIB")
            }.senyumCard()
            SenyumAction("Pilih jadwal") { a.begin(clinic, day: 16) }
        }.navigationTitle("Profil dokter")
    }
}
