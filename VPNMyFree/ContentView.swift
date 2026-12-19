import SwiftUI
import UniformTypeIdentifiers

// MARK: - SignVPN theme: xanh dương / trắng gradient, bo tròn, công nghệ mạng

enum SignTheme {
    static let deepBlue = Color(red: 0.02, green: 0.18, blue: 0.55)
    static let blue = Color(red: 0.05, green: 0.42, blue: 1.0)
    static let sky = Color(red: 0.25, green: 0.75, blue: 1.0)
    static let ice = Color(red: 0.88, green: 0.95, blue: 1.0)
    static let background = LinearGradient(
        colors: [deepBlue, blue, sky.opacity(0.85), ice, .white],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let buttonGradient = LinearGradient(
        colors: [blue, sky], startPoint: .leading, endPoint: .trailing)
    static let radius: CGFloat = 28
}

/// Nền công nghệ mạng: lưới grid + nút node phát sáng nối nhau + vòng orbit.
struct NetworkBackground: View {
    var body: some View {
        ZStack {
            SignTheme.background
            Canvas { context, size in
                // Grid mờ
                let step: CGFloat = 44
                var grid = Path()
                var x: CGFloat = 0
                while x <= size.width { grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height)); x += step }
                var y: CGFloat = 0
                while y <= size.height { grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y)); y += step }
                context.stroke(grid, with: .color(.white.opacity(0.10)), lineWidth: 1)

                // Node mạng + đường nối (tọa độ tỉ lệ, gợi bản đồ kết nối toàn cầu)
                let pts: [CGPoint] = [
                    (0.08, 0.10), (0.30, 0.06), (0.55, 0.12), (0.82, 0.07), (0.95, 0.20),
                    (0.15, 0.28), (0.42, 0.24), (0.70, 0.30), (0.90, 0.42),
                    (0.06, 0.48), (0.33, 0.44), (0.60, 0.52), (0.85, 0.62),
                    (0.18, 0.70), (0.48, 0.74), (0.78, 0.82), (0.35, 0.92), (0.65, 0.95)
                ].map { CGPoint(x: $0.0 * size.width, y: $0.1 * size.height) }
                let links = [(0,1),(1,2),(2,3),(3,4),(0,5),(1,6),(2,7),(4,8),(5,6),(6,7),(7,8),
                             (5,9),(6,10),(7,11),(8,12),(9,10),(10,11),(11,12),
                             (9,13),(10,14),(11,15),(13,14),(14,15),(13,16),(14,17),(15,17)]
                var lines = Path()
                for (a, b) in links { lines.move(to: pts[a]); lines.addLine(to: pts[b]) }
                context.stroke(lines, with: .color(.white.opacity(0.28)), lineWidth: 1.2)
                for (i, p) in pts.enumerated() {
                    let r: CGFloat = i % 4 == 0 ? 5 : 3
                    context.fill(Path(ellipseIn: CGRect(x: p.x - r * 2.2, y: p.y - r * 2.2, width: r * 4.4, height: r * 4.4)),
                                 with: .color(.cyan.opacity(0.25)))
                    context.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                                 with: .color(.white.opacity(0.95)))
                }
            }
            // Quầng sáng mềm
            Circle().fill(Color.cyan.opacity(0.35)).frame(width: 320, height: 320)
                .blur(radius: 70).offset(x: 150, y: -260)
            Circle().fill(Color.white.opacity(0.45)).frame(width: 280, height: 280)
                .blur(radius: 80).offset(x: -160, y: 320)
        }.ignoresSafeArea()
    }
}

/// Thẻ kính bo tròn lớn dùng khắp app.
struct GlassCard<Content: View>: View {
    var tint: Color = .white
    @ViewBuilder var content: Content
    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: SignTheme.radius, style: .continuous)
                    .fill(tint.opacity(0.88))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: SignTheme.radius, style: .continuous))
            )
            .overlay(RoundedRectangle(cornerRadius: SignTheme.radius, style: .continuous)
                .stroke(LinearGradient(colors: [.white.opacity(0.95), SignTheme.sky.opacity(0.55)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.4))
            .shadow(color: SignTheme.deepBlue.opacity(0.28), radius: 18, x: 0, y: 10)
    }
}

struct SignButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(.white)
            .padding(.vertical, 14).frame(maxWidth: .infinity)
            .background(SignTheme.buttonGradient, in: Capsule())
            .shadow(color: SignTheme.blue.opacity(0.45), radius: 12, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Màn hình chính

struct ContentView: View {
    @State private var configs: [VPNConfig] = KeychainStore.load()
    @StateObject private var vpn = VPNConnectionManager()
    @AppStorage("signvpn.selectedState") private var selectedStateCode: String = ""
    @State private var sheet: SheetKind?
    @State private var pulse = false

    enum SheetKind: Identifiable {
        case add(stateCode: String)
        case guide(USState)
        var id: String {
            switch self {
            case .add(let code): return "add-\(code)"
            case .guide(let state): return "guide-\(state.code)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NetworkBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        statusCard
                        stateSection
                        notice
                        configSection
                        Link(destination: URL(string: "https://www.speedtest.net")!) {
                            HStack(spacing: 10) {
                                Image(systemName: "gauge.with.needle.fill")
                                Text("Đo tốc độ mạng")
                                Spacer()
                                Image(systemName: "arrow.up.right.circle.fill")
                            }.font(.headline).foregroundStyle(SignTheme.deepBlue)
                                .padding(18)
                        }
                        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: SignTheme.radius, style: .continuous))
                        .shadow(color: SignTheme.deepBlue.opacity(0.22), radius: 14, x: 0, y: 8)
                    }.padding(.horizontal, 18).padding(.bottom, 28)
                }
            }
            .navigationTitle("SignVPN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button { sheet = .add(stateCode: selectedStateCode) } label: {
                    Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(.white)
                }
            }
            .sheet(item: $sheet) { kind in
                switch kind {
                case .add(let code):
                    AddView(preselectedStateCode: code) { config in
                        save(config)
                        // Nhập xong tự chọn tiểu bang của config và thử kết nối luôn
                        if let state = config.taggedState {
                            selectedStateCode = state.code
                            Task { await vpn.connect(config: config, state: state) }
                        }
                    }
                case .guide(let state):
                    StateGuideView(state: state) {
                        sheet = .add(stateCode: state.code)
                    }
                }
            }
        }.tint(SignTheme.blue)
    }

    // MARK: - Chọn tiểu bang -> tự kết nối

    func tapState(_ state: USState) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selectedStateCode = state.code }
        if let config = configs.first(where: { $0.matches(state) }) {
            // Đã có config của tiểu bang này: chọn và kết nối luôn
            Task { await vpn.connect(config: config, state: state) }
        } else {
            // Chưa có config: mở hướng dẫn lấy config đúng tiểu bang đó
            sheet = .guide(state)
        }
    }

    func save(_ config: VPNConfig) {
        configs.append(config)
        KeychainStore.save(configs)
    }

    func update(_ config: VPNConfig) {
        if let i = configs.firstIndex(where: { $0.id == config.id }) { configs[i] = config }
        KeychainStore.save(configs)
    }

    // MARK: - Sections

    var header: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(.white.opacity(0.35), lineWidth: 1.5).frame(width: 118, height: 118)
                Circle().stroke(.white.opacity(0.18), lineWidth: 1).frame(width: 146, height: 146)
                    .scaleEffect(pulse ? 1.06 : 0.96).opacity(pulse ? 0.5 : 1)
                Circle().fill(LinearGradient(colors: [.white, SignTheme.ice],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 92, height: 92)
                    .shadow(color: .cyan.opacity(0.65), radius: 22, x: 0, y: 8)
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(LinearGradient(colors: [SignTheme.blue, SignTheme.sky],
                                                    startPoint: .top, endPoint: .bottom))
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { pulse = true }
            }
            Text("SignVPN").font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(.white).shadow(color: SignTheme.deepBlue.opacity(0.45), radius: 10, y: 4)
            Text("VPN Mỹ • Chọn tiểu bang là tự động kết nối")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
            HStack(spacing: 8) {
                chip("WireGuard", icon: "bolt.fill")
                chip("Server Mỹ", icon: "globe.americas.fill")
                chip("Miễn phí", icon: "gift.fill")
            }
        }.padding(.top, 14)
    }

    func chip(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon).font(.caption.bold()).foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(.white.opacity(0.20), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.45), lineWidth: 1))
    }

    var statusCard: some View {
        GlassCard {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill((vpn.isConnected ? Color.green : SignTheme.blue).opacity(0.16))
                            .frame(width: 46, height: 46)
                        Image(systemName: vpn.isConnected ? "lock.shield.fill" : "antenna.radiowaves.left.and.right")
                            .foregroundStyle(vpn.isConnected ? .green : SignTheme.blue)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(vpn.isConnected ? "Đã bảo vệ" : "Trạng thái kết nối")
                            .font(.headline).foregroundStyle(SignTheme.deepBlue)
                        Text(vpn.statusText).font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Circle().fill(vpn.isConnected ? Color.green : Color.gray.opacity(0.5))
                        .frame(width: 13, height: 13)
                        .shadow(color: (vpn.isConnected ? Color.green : Color.clear).opacity(0.8), radius: 7)
                    if vpn.isBusy { ProgressView().tint(SignTheme.blue) }
                }
                if vpn.isConnected {
                    Button(role: .destructive) { vpn.disconnect() } label: {
                        Label("Ngắt kết nối", systemImage: "power")
                    }.buttonStyle(SignButtonStyle())
                }
            }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    var stateSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse").foregroundStyle(.white)
                Text("Chọn tiểu bang 🇺🇸").font(.title3.bold()).foregroundStyle(.white)
                Spacer()
                Text("\(configs.count) config").font(.caption.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.white.opacity(0.22), in: Capsule())
            }
            Text("Chạm vào tiểu bang: đã có config thì SignVPN tự kết nối ngay, chưa có thì app chỉ cách lấy config miễn phí đúng tiểu bang đó rồi nhập vào là kết nối.")
                .font(.footnote).foregroundStyle(.white.opacity(0.94))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(USStates.all) { state in
                    Button { tapState(state) } label: { stateCard(state) }.buttonStyle(.plain)
                }
            }
        }
    }

    func stateCard(_ state: USState) -> some View {
        let hasConfig = configs.contains { $0.matches(state) }
        let selected = selectedStateCode == state.code
        return GlassCard(tint: selected ? SignTheme.ice : .white) {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(state.code).font(.caption.bold()).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(SignTheme.buttonGradient, in: Capsule())
                    Spacer()
                    Image(systemName: hasConfig ? "bolt.circle.fill" : "arrow.down.circle.fill")
                        .font(.title3).foregroundStyle(hasConfig ? .green : .orange)
                }
                Text(state.city).font(.headline).foregroundStyle(SignTheme.deepBlue)
                Text(state.name).font(.subheadline).foregroundStyle(.secondary)
                Label(hasConfig ? "Chạm để kết nối" : "Chạm để lấy config free",
                      systemImage: hasConfig ? "play.circle.fill" : "tray.and.arrow.down.fill")
                    .font(.caption.bold()).foregroundStyle(hasConfig ? .green : .orange)
                Text(state.availabilityText).font(.caption2).foregroundStyle(.secondary)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }.padding(16).frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
        }
        .overlay(RoundedRectangle(cornerRadius: SignTheme.radius, style: .continuous)
            .stroke(selected ? SignTheme.blue : Color.clear, lineWidth: 3))
        .scaleEffect(selected ? 1.02 : 1)
    }

    var notice: some View {
        GlassCard(tint: Color(red: 1.0, green: 0.97, blue: 0.86)) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.shield.fill").foregroundStyle(.orange).font(.title3)
                Text("Nói thật: SignVPN không thể nhúng sẵn tài khoản/khóa Proton hay Windscribe dùng chung — mỗi config WireGuard gắn với tài khoản của riêng bạn, nên lần đầu ở mỗi tiểu bang bạn cần tải config miễn phí rồi nhập vào, từ lần sau chạm là tự kết nối. Tunnel thật trên iOS cần NetworkExtension entitlement + ký bằng Apple Developer account; IPA unsigned không bật được tunnel.")
                    .font(.footnote).foregroundStyle(Color(red: 0.35, green: 0.25, blue: 0.05))
            }.padding(18)
        }
    }

    var configSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "key.fill").foregroundStyle(.white)
                Text("Config đã lưu (\(configs.count))").font(.title3.bold()).foregroundStyle(.white)
            }
            if configs.isEmpty {
                GlassCard {
                    VStack(spacing: 8) {
                        Image(systemName: "tray").font(.title2).foregroundStyle(SignTheme.blue)
                        Text("Chưa có config nào. Chọn một tiểu bang ở trên để lấy config miễn phí.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }.padding(20).frame(maxWidth: .infinity)
                }
            }
            ForEach(configs) { config in
                HStack(spacing: 10) {
                    NavigationLink {
                        DetailView(config: config, onUpdate: update) {
                            if let state = config.taggedState { selectedStateCode = state.code }
                            Task { await vpn.connect(config: config, state: config.taggedState) }
                        }
                    } label: { card(config) }.buttonStyle(.plain)
                    Button(role: .destructive) {
                        configs.removeAll { $0.id == config.id }
                        KeychainStore.save(configs)
                    } label: {
                        Image(systemName: "trash.fill").foregroundStyle(.white)
                            .padding(12).background(Color.red.opacity(0.85), in: Circle())
                    }
                }
            }
        }
    }

    func card(_ c: VPNConfig) -> some View {
        GlassCard {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(SignTheme.buttonGradient).frame(width: 52, height: 52)
                    Image(systemName: "network").foregroundStyle(.white).font(.title3)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(c.name).font(.headline).foregroundStyle(SignTheme.deepBlue).lineLimit(1)
                    Text("\(c.provider) • \(c.taggedState?.label ?? c.countryGuess)")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Text("Endpoint: \(c.endpoint)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    Text("PrivateKey: \(c.maskedPrivateKey)").font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right.circle.fill").foregroundStyle(SignTheme.sky)
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Hướng dẫn lấy config theo tiểu bang

struct StateGuideView: View {
    let state: USState
    var onImport: () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                NetworkBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("🇺🇸 \(state.label)").font(.title.bold()).foregroundStyle(.white)
                            Text(state.availabilityText).font(.subheadline).foregroundStyle(.white.opacity(0.92))
                        }

                        guideCard(title: "Cách 1 — Windscribe Free (chọn được thành phố)", icon: "wind") {
                            if state.windscribeFree {
                                Text("1. Đăng ký Windscribe, xác nhận email để nhận 10GB/tháng.")
                                Text("2. Vào My Account → Config Generator → WireGuard.")
                                Text("3. Chọn location \(state.city) (\(state.name)), bấm Generate rồi tải file .conf.")
                                Text("4. Quay lại SignVPN bấm “Nhập config” — app tự gắn thẻ \(state.code) và thử kết nối luôn.")
                            } else {
                                Text("Windscribe Free hiện không chắc có thành phố \(state.city) trong Config Generator (danh sách thay đổi theo thời gian). Hãy kiểm tra trong tài khoản của bạn; nếu không có, chọn thành phố Mỹ gần nhất như Los Angeles, Dallas hoặc Chicago.")
                            }
                            Link("Mở Windscribe — Config Generator",
                                 destination: URL(string: "https://windscribe.com/myaccount")!)
                                .font(.subheadline.bold()).foregroundStyle(SignTheme.blue)
                        }

                        guideCard(title: "Cách 2 — Proton VPN Free (không chọn tiểu bang)", icon: "atom") {
                            Text("Proton Free không cho chọn tiểu bang/thành phố: hãng tự cấp server, có thể không đúng \(state.name). Không giới hạn dung lượng, hợp dùng lâu dài nếu bạn không cần đúng tiểu bang.")
                            Text("1. Đăng nhập Proton, vào Downloads → WireGuard configuration.")
                            Text("2. Tạo và tải file .conf cho server Mỹ được cấp.")
                            Text("3. Nhập vào SignVPN, gắn thẻ tiểu bang theo server thực tế nếu biết.")
                            Link("Mở Proton — Downloads",
                                 destination: URL(string: "https://account.protonvpn.com/downloads")!)
                                .font(.subheadline.bold()).foregroundStyle(SignTheme.blue)
                        }

                        if state.privadoFree {
                            guideCard(title: "PrivadoVPN Free", icon: "lock.fill") {
                                Text("Privado Free cho chọn 4 thành phố Mỹ (gồm \(state.city)) trong app của hãng, 10GB/tháng. SignVPN chỉ nhập được config WireGuard nếu tài khoản của bạn xuất được file .conf; không xuất được thì dùng app Privado trực tiếp.")
                            }
                        }

                        Button {
                            dismiss()
                            // Đợi sheet đóng rồi mở màn hình nhập config
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onImport() }
                        } label: {
                            Label("Nhập config cho \(state.city)", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SignButtonStyle())

                        Text("Mỗi config gắn với tài khoản của riêng bạn nên SignVPN không nhúng sẵn khóa dùng chung được. Nhập một lần, các lần sau chạm vào \(state.city) là tự kết nối.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.92))
                    }.padding(18)
                }
            }
            .navigationTitle("Lấy config \(state.code)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Đóng") { dismiss() }.foregroundStyle(.white) }
        }.tint(SignTheme.blue)
    }

    func guideCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: icon).font(.headline).foregroundStyle(SignTheme.deepBlue)
                content()
            }.font(.subheadline).foregroundStyle(.primary)
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Thêm / nhập config

struct AddView: View {
    @Environment(\.dismiss) var dismiss
    var preselectedStateCode: String = ""
    var onSave: (VPNConfig) -> Void
    @State private var name = ""
    @State private var raw = ""
    @State private var picking = false
    @State private var stateCode = ""
    @State private var provider = "Windscribe"

    var body: some View {
        NavigationStack {
            ZStack {
                NetworkBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Label("Thông tin config", systemImage: "doc.badge.plus")
                                    .font(.headline).foregroundStyle(SignTheme.deepBlue)
                                TextField("Tên config (vd Windscribe Los Angeles)", text: $name)
                                    .textFieldStyle(.roundedBorder)
                                Picker("Nhà cung cấp", selection: $provider) {
                                    Text("Windscribe").tag("Windscribe")
                                    Text("Proton").tag("Proton")
                                    Text("Khác").tag("Khác")
                                }.pickerStyle(.segmented)
                                Picker("Tiểu bang", selection: $stateCode) {
                                    Text("Tự nhận diện / chưa rõ").tag("")
                                    ForEach(USStates.all) { state in
                                        Text("\(state.city), \(state.name) (\(state.code))").tag(state.code)
                                    }
                                }
                                Button { picking = true } label: {
                                    Label("Chọn file .conf", systemImage: "folder.fill")
                                        .font(.headline).foregroundStyle(SignTheme.blue)
                                        .padding(.vertical, 13).frame(maxWidth: .infinity)
                                        .background(SignTheme.ice, in: Capsule())
                                }
                            }.padding(18)
                        }
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Hoặc dán nội dung config", systemImage: "text.badge.plus")
                                    .font(.headline).foregroundStyle(SignTheme.deepBlue)
                                TextEditor(text: $raw).frame(minHeight: 220).font(.caption.monospaced())
                                    .scrollContentBackground(.hidden)
                                    .padding(10)
                                    .background(Color.white.opacity(0.75),
                                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                Text("PrivateKey chỉ lưu trong Keychain trên máy bạn và luôn được che trên giao diện SignVPN.")
                                    .font(.caption).foregroundStyle(.secondary)
                            }.padding(18)
                        }
                        Button {
                            onSave(VPNConfig.parse(name: name, raw: raw, stateCode: stateCode, provider: provider))
                            dismiss()
                        } label: {
                            Label("Lưu vào Keychain và kết nối", systemImage: "bolt.fill")
                        }.buttonStyle(SignButtonStyle()).disabled(raw.isEmpty).opacity(raw.isEmpty ? 0.55 : 1)
                    }.padding(18)
                }
            }
            .navigationTitle("Thêm config")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Hủy") { dismiss() }.foregroundStyle(.white) }
            .onAppear { if stateCode.isEmpty { stateCode = preselectedStateCode } }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.data, .text]) { result in
                if case .success(let url) = result, url.startAccessingSecurityScopedResource() {
                    raw = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
                    if name.isEmpty { name = url.deletingPathExtension().lastPathComponent }
                    url.stopAccessingSecurityScopedResource()
                }
            }
        }.tint(SignTheme.blue)
    }
}

// MARK: - Chi tiết config

struct DetailView: View {
    @State var config: VPNConfig
    var onUpdate: (VPNConfig) -> Void
    var onConnect: () -> Void

    var body: some View {
        ZStack {
            NetworkBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Label("Tiểu bang", systemImage: "mappin.and.ellipse")
                                .font(.headline).foregroundStyle(SignTheme.deepBlue)
                            Picker("Gắn thẻ tiểu bang", selection: $config.stateCode) {
                                Text("Chưa gắn").tag("")
                                ForEach(USStates.all) { state in
                                    Text("\(state.city), \(state.name) (\(state.code))").tag(state.code)
                                }
                            }
                            .onChange(of: config.stateCode) { _ in onUpdate(config) }
                            Picker("Nhà cung cấp", selection: $config.provider) {
                                Text("Windscribe").tag("Windscribe")
                                Text("Proton").tag("Proton")
                                Text("Khác").tag("Khác")
                            }.pickerStyle(.segmented)
                            .onChange(of: config.provider) { _ in onUpdate(config) }
                        }.padding(18)
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Thông tin config", systemImage: "network")
                                .font(.headline).foregroundStyle(SignTheme.deepBlue)
                            row("Quốc gia dự đoán", config.countryGuess)
                            row("Endpoint", config.endpoint)
                            row("Address", config.address)
                            row("DNS", config.dns)
                            row("AllowedIPs", config.allowedIPs)
                            row("PersistentKeepalive", config.keepalive)
                            row("PublicKey", config.publicKey)
                            row("PrivateKey (đã che)", config.maskedPrivateKey)
                        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button { onConnect() } label: {
                        Label("Kết nối ngay", systemImage: "bolt.fill")
                    }.buttonStyle(SignButtonStyle())
                    Text("Cần ký SignVPN bằng Apple Developer account, bật NetworkExtension + App Group, thêm WireGuardKit cho target PacketTunnel. Bản unsigned chưa bật tunnel được.")
                        .font(.footnote).foregroundStyle(.white.opacity(0.94))
                }.padding(18)
            }
        }
        .navigationTitle(config.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    func row(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(.caption.bold()).foregroundStyle(SignTheme.blue)
            Text(v.isEmpty ? "—" : v).font(.subheadline.monospaced()).foregroundStyle(.primary)
                .textSelection(.enabled)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
