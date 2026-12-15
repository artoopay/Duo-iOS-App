// In-memory demo authentication. No email or patient data leaves this process.
import SwiftUI
import Foundation

struct SenyumEntry: View {
    @State private var session = SenyumSession()
    private enum Step { case login, register, verify }
    private let clinics = ["Kemang", "Bintaro"]
    private let blue = SenyumStyle.blue
    @State private var step = Step.login
    @State private var registering = false
    @State private var email = SenyumSession.demo
    @State private var fullName = ""
    @State private var branch = 0
    @State private var code = ""
    @State private var demoCode = "482619"
    @State private var error = ""
    private var key: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var panelHeight: CGFloat { step == .register ? 293 : step == .verify ? 356 : 429 }
    private var title: String { step == .register ? "Buat akun" : step == .verify ? "Cek email kamu" : "Selamat datang" }

    var body: some View {
        Group {
            if let account = session.active {
                SenyumTabs(logout: {
                    step = .login
                    registering = false
                    fullName = ""
                    branch = 0
                    session.logout()
                }).environment(account)
            } else {
                GeometryReader { geo in
                    ScrollView {
                        VStack(spacing: -36) {
                            ZStack(alignment: .topLeading) {
                                Image("DuoOrbit").resizable().scaledToFill()
                                    .frame(width: geo.size.width, height: panelHeight - 32)
                                    .clipped().padding(.top, 32)
                                if step == .login {
                                    Text("duo").font(.system(size: 36, weight: .heavy, design: .rounded))
                                        .tracking(-2).foregroundStyle(.white)
                                        .padding(.leading, 24).padding(.top, geo.safeAreaInsets.top + 6)
                                } else {
                                    Button(action: back) {
                                        Image(systemName: "chevron.left").font(.headline)
                                            .frame(width: 44, height: 44).background(.thinMaterial, in: Circle())
                                    }.accessibilityLabel("Kembali")
                                        .padding(.leading, 20).padding(.top, geo.safeAreaInsets.top + 4)
                                }
                            }.frame(width: geo.size.width, height: panelHeight)
                                .background(blue)
                            entryPanel.frame(width: geo.size.width, alignment: .leading)
                        }
                    }
                    .background(Color(uiColor: .systemBackground))
                    .scrollDismissesKeyboard(.interactively)
                    .ignoresSafeArea(.container, edges: .top)
                }
            }
        }
        .tint(SenyumStyle.accent)
        .environment(\.locale, Locale(identifier: "id_ID"))
        .environment(\.timeZone, jakarta)
    }

    private var entryPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text(step == .verify
                     ? "Gunakan kode demo untuk \(key). Tidak ada email yang dikirim."
                     : step == .register ? "Atur profil untuk kunjungan pertamamu."
                     : "Masuk untuk melihat jadwal dan mengatur kunjunganmu di Senyum Sehat.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            if step == .verify {
                Text("Kode verifikasi").font(.subheadline.bold())
                ZStack {
                    HStack(spacing: 7) {
                        ForEach(0..<6, id: \.self) { index in
                            Text(index < code.count ? String(Array(code)[index]) : " ")
                                .font(.title2.monospacedDigit()).frame(maxWidth: .infinity, minHeight: 56)
                                .background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: 15))
                                .overlay(RoundedRectangle(cornerRadius: 15).stroke(index == code.count ? blue : .clear))
                        }
                    }.accessibilityHidden(true)
                    TextField("", text: $code).accessibilityLabel("Kode verifikasi enam angka")
                        .textContentType(.oneTimeCode).keyboardType(.numberPad)
                        .foregroundStyle(.clear).tint(.clear).frame(height: 56).contentShape(Rectangle())
                        .onChange(of: code) { _, value in
                            code = String(value.filter { $0.isASCII && $0.isNumber }.prefix(6))
                            error = ""
                        }
                }
                Button("Gunakan kode demo \(demoCode)") { code = demoCode; error = "" }
                    .frame(maxWidth: .infinity, minHeight: 44)
            } else {
                if step == .register {
                    field("Nama lengkap", hint: "Nama kamu", symbol: "person.circle", value: $fullName)
                }
                field("Email", hint: "nama@example.com", symbol: "envelope", value: $email)
                    .keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                if step == .register {
                    Text("Klinik pilihan").font(.subheadline.bold())
                    Picker("Klinik pilihan", selection: $branch) {
                        ForEach(clinics.indices, id: \.self) { i in Text(clinics[i]).tag(i) }
                    }.pickerStyle(.segmented)
                } else {
                    Text("Gunakan email contoh untuk mencoba demo.").font(.footnote).foregroundStyle(.secondary)
                }
            }
            if !error.isEmpty { Text(error).font(.footnote).foregroundStyle(.red) }
            Button(action: advance) {
                HStack {
                    Text(step == .verify ? (registering ? "Buat akun & masuk" : "Masuk") : "Lanjutkan")
                    Image(systemName: "arrow.right")
                }.font(.headline).frame(maxWidth: .infinity, minHeight: 34)
            }.buttonStyle(.borderedProminent).tint(blue).buttonBorderShape(.capsule).controlSize(.large)
            HStack {
                Spacer()
                if step == .verify {
                    Button("Buat kode baru") {
                        demoCode = String(((Int(demoCode) ?? 0) + 114257) % 900000 + 100000)
                        code = ""
                        error = ""
                    }
                } else {
                    Text(step == .login ? "Belum punya akun?" : "Sudah punya akun?").foregroundStyle(.secondary)
                    Button(step == .login ? "Daftar" : "Masuk") {
                        if step == .login {
                            if key == SenyumSession.demo { email = "" }
                            fullName = ""
                            branch = 0
                            step = .register
                        } else { back() }
                        error = ""
                    }
                }
                Spacer()
            }.font(.subheadline).frame(minHeight: 44)
        }
        .padding(.horizontal, 26).padding(.vertical, 30)
        .background(Color(uiColor: .systemBackground),
                    in: UnevenRoundedRectangle(topLeadingRadius: 37, topTrailingRadius: 37))
    }

    private func field(_ label: String, hint: String, symbol: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.subheadline.bold())
            HStack(spacing: 12) {
                Image(systemName: symbol).foregroundStyle(.secondary)
                TextField(hint, text: value).accessibilityLabel(label).onSubmit(advance)
                    .onChange(of: value.wrappedValue) { _, input in
                        let limit = symbol == "envelope" ? 80 : 48
                        if input.count > limit { value.wrappedValue = String(input.prefix(limit)) }
                    }
            }
            .padding(.horizontal).frame(minHeight: 56)
            .background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: 18))
        }
    }

    private func back() {
        error = ""
        code = ""
        if step == .verify { step = registering ? .register : .login }
        else { step = .login; if key.isEmpty { email = SenyumSession.demo } }
    }

    private func advance() {
        error = ""
        if step == .verify {
            guard code == demoCode else { error = "Kode belum sesuai. Gunakan kode demo di atas."; return }
            session.enter(key, registration: registering ? fullName : nil,
                          preference: branch == 0 ? .kemang : .bintaro)
            code = ""
            return
        }
        registering = step == .register
        fullName = fullName.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if registering && (!(2...48).contains(fullName.count) ||
            !fullName.contains(where: \.isLetter) ||
            !fullName.allSatisfy({ $0.isLetter || " .’'-".contains($0) })) {
            error = "Isi nama lengkap, minimal dua karakter."
            return
        }
        guard key.count <= 80, key.range(of: #"^[^\s@"']+@[^\s@"']+\.[^\s@"']+$"#,
                                         options: .regularExpression) != nil else {
            error = "Periksa kembali alamat email kamu."
            return
        }
        if registering && session.contains(key) { error = "Email sudah terdaftar. Pilih Masuk."; return }
        if !registering && !session.contains(key) {
            error = "Email belum terdaftar. Pilih Daftar atau gunakan dewi@example.com."
            return
        }
        demoCode = "482619"
        code = ""
        step = .verify
    }
}

#Preview("Senyum · Masuk") { SenyumEntry() }
