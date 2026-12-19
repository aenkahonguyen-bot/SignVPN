import SwiftUI
import UniformTypeIdentifiers

// SignVPN UI theo chatbot.io UI Kit: trắng, teal/xanh lá gradient, navy, bo tròn lớn
enum Kit {
    static let teal = Color(red: 0.05, green: 0.78, blue: 0.72)
    static let cyan = Color(red: 0.10, green: 0.75, blue: 0.95)
    static let green = Color(red: 0.10, green: 0.85, blue: 0.35)
    static let navy = Color(red: 0.05, green: 0.10, blue: 0.18)
    static let grad = LinearGradient(colors: [teal, green], startPoint: .leading, endPoint: .trailing)
    static let gradSoft = LinearGradient(colors: [teal.opacity(0.16), green.opacity(0.16)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct ContentView: View {
    @StateObject private var vpn = VPNConnectionManager()
    @State private var configs: [VPNConfig] = KeychainStore.load()
    @State private var tab = 0
    @State private var search = ""
    @State private var selected: USState?
    @State private var busyState: String?
    @State private var notice = ""
    @State private var showImport = false
    @State private var pasteText = ""
    @State private var importState: USState?

    var filtered: [USState] {
        search.isEmpty ? USStates.all : USStates.all.filter { ($0.label + $0.code).lowercased().contains(search.lowercased()) }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            Circle().fill(Kit.teal.opacity(0.10)).frame(width: 340).offset(x: 170, y: -330)
            Circle().fill(Kit.green.opacity(0.10)).frame(width: 260).offset(x: -180, y: -180)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    if tab == 0 { home } else if tab == 1 { statesSection } else if tab == 2 { savedSection } else { accountSection }
                    Spacer(minLength: 110)
                }.padding(.horizontal, 22).padding(.top, 14)
            }
            bottomBar
        }
        .sheet(isPresented: $showImport) { importSheet }
    }

    var header: some View {
        HStack {
            HStack(spacing: 10) {
                ZStack { RoundedRectangle(cornerRadius: 16).fill(Kit.grad).frame(width: 48, height: 48)
                    Image(systemName: "shield.fill").foregroundColor(.white).font(.title3) }
                VStack(alignment: .leading, spacing: 1) {
                    Text("SignVPN").font(.title2.bold()).foregroundColor(Kit.navy)
                    Text("VPN Mỹ • chạm là kết nối").font(.caption).foregroundColor(.gray)
                }
            }
            Spacer()
            Text(vpn.isConnected ? "● Online" : "○ Offline").font(.caption.bold())
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Kit.gradSoft).clipShape(Capsule()).foregroundColor(Kit.navy)
        }
    }

    var home: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Hello, Hoang!").font(.system(size: 30, weight: .bold)).foregroundColor(Kit.navy)
                Text("Hôm nay bạn muốn kết nối tới tiểu bang nào?").foregroundColor(.gray)
            }
            HStack { Image(systemName: "magnifyingglass").foregroundColor(.gray)
                TextField("Tìm tiểu bang, thành phố…", text: $search)
                Image(systemName: "slider.horizontal.3").foregroundColor(Kit.teal) }
                .padding(16).background(Color.gray.opacity(0.07)).clipShape(RoundedRectangle(cornerRadius: 20))

            // Thẻ trạng thái kiểu Get Started / Access trong kit
            VStack(alignment: .leading, spacing: 14) {
                HStack { Image(systemName: "antenna.radiowaves.left.and.right").font(.title).foregroundColor(.white)
                    VStack(alignment: .leading) {
                        Text(selected?.label ?? "Chưa chọn tiểu bang").font(.headline).foregroundColor(.white)
                        Text(vpn.statusText).font(.caption).foregroundColor(.white.opacity(0.85)).lineLimit(3)
                    }; Spacer() }
                Button(vpn.isConnected ? "Ngắt kết nối" : "Chọn nhanh California") {
                    if vpn.isConnected { vpn.disconnect() } else if let ca = USStates.byCode("CA") { tap(ca) }
                }.font(.headline).foregroundColor(Kit.navy).frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 18))
            }.padding(22).background(Kit.grad).clipShape(RoundedRectangle(cornerRadius: 30))
                .shadow(color: Kit.teal.opacity(0.35), radius: 18, y: 10)

            if !notice.isEmpty {
                Text(notice).font(.footnote).foregroundColor(Kit.navy).padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading).background(Kit.gradSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            statesSection
            savedSection
        }
    }

    var statesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("Popular States").font(.title3.bold()).foregroundColor(Kit.navy); Spacer()
                Text("12 bang").font(.caption).foregroundColor(.gray) }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(filtered) { st in stateCard(st) }
            }
        }
    }

    func stateCard(_ st: USState) -> some View {
        let has = configs.contains { $0.matches(st) }
        return Button { tap(st) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Text(st.code).font(.caption.bold()).foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5).background(Kit.grad).clipShape(Capsule())
                    Spacer()
                    if busyState == st.code { ProgressView() }
                    else { Image(systemName: has ? "checkmark.circle.fill" : "bolt.circle.fill")
                        .foregroundColor(has ? Kit.green : Kit.cyan) } }
                Text(st.city).font(.headline).foregroundColor(Kit.navy).lineLimit(1)
                Text(st.name).font(.caption).foregroundColor(.gray)
                Text(has ? "Đã có config • chạm kết nối" : "Chạm để tự lấy config")
                    .font(.caption2.bold()).foregroundColor(Kit.teal).lineLimit(1)
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(selected?.code == st.code ? Kit.teal : Color.gray.opacity(0.12), lineWidth: selected?.code == st.code ? 2 : 1))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
        }.buttonStyle(.plain)
    }

    var savedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("History").font(.title3.bold()).foregroundColor(Kit.navy); Spacer()
                Button("Nhập config") { importState = selected; showImport = true }
                    .font(.caption.bold()).foregroundColor(Kit.teal) }
            if configs.isEmpty {
                Text("Chưa có config nào. Chạm một tiểu bang ở trên, app sẽ tự tìm server Mỹ công khai còn sống, lưu config rồi gọi kết nối.")
                    .font(.footnote).foregroundColor(.gray).padding(16)
                    .background(Color.gray.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 20))
            }
            ForEach(configs) { c in
                HStack(spacing: 12) {
                    ZStack { Circle().fill(Kit.gradSoft).frame(width: 44, height: 44)
                        Image(systemName: "lock.shield.fill").foregroundColor(Kit.teal) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.name).font(.subheadline.bold()).foregroundColor(Kit.navy).lineLimit(1)
                        Text("\(c.provider) • \(c.endpoint.isEmpty ? "OpenVPN" : c.endpoint)")
                            .font(.caption).foregroundColor(.gray).lineLimit(1)
                    }; Spacer()
                    Button { if let st = c.taggedState { selected = st }; Task { await vpn.connect(config: c, state: c.taggedState) } }
                        label: { Image(systemName: "play.circle.fill").font(.title2).foregroundColor(Kit.green) }
                    Button(role: .destructive) { configs.removeAll { $0.id == c.id }; KeychainStore.save(configs) }
                        label: { Image(systemName: "trash").foregroundColor(.red.opacity(0.7)) }
                }.padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
            }
        }
    }

    var accountSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Account").font(.title.bold()).foregroundColor(Kit.navy)
            infoCard("Tự động config", "Chạm tiểu bang: app ưu tiên config đã lưu; chưa có thì tự tải danh sách server Mỹ công khai (VPN Gate), chọn server nhanh nhất còn sống, lưu config và gọi kết nối. Không nhúng khóa riêng của Proton/Windscribe vì đó là khóa theo tài khoản, nhúng vào app ai cũng trích xuất được và hãng sẽ khóa.")
            infoCard("Giới hạn iOS", "Tunnel thật cần NetworkExtension entitlement + ký Apple Developer. IPA chưa ký chỉ mở giao diện/quản lý config, iOS sẽ chặn bật tunnel và app báo rõ, không giả vờ đã kết nối.")
            infoCard("Muốn 1 chạm thật 100%", "Dùng VPS Mỹ của riêng bạn: app xin config riêng cho máy bạn từ server của bạn, chọn bang nào có VPS ở đó là kết nối ngay, mạnh và ổn định nhất.")
            Link("Kiểm tra tốc độ / IP", destination: URL(string: "https://speedtest.net")!)
                .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(Kit.grad).clipShape(RoundedRectangle(cornerRadius: 20))
        }
    }

    func infoCard(_ t: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(t).font(.headline).foregroundColor(Kit.navy)
            Text(b).font(.footnote).foregroundColor(.gray)
        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Kit.gradSoft).clipShape(RoundedRectangle(cornerRadius: 24))
    }

    var bottomBar: some View {
        HStack {
            navItem(0, "house.fill", "Home"); navItem(1, "globe", "States")
            navItem(2, "bookmark.fill", "Saved"); navItem(3, "person.fill", "Account")
        }.padding(.horizontal, 18).padding(.vertical, 14)
            .background(Kit.navy).clipShape(RoundedRectangle(cornerRadius: 30))
            .padding(.horizontal, 18).padding(.bottom, 10)
            .shadow(color: Kit.navy.opacity(0.35), radius: 16, y: 8)
    }
    func navItem(_ i: Int, _ icon: String, _ label: String) -> some View {
        Button { tab = i } label: {
            VStack(spacing: 3) { Image(systemName: icon)
                Text(label).font(.caption2.bold()) }
                .foregroundColor(tab == i ? Kit.green : .white.opacity(0.65))
                .frame(maxWidth: .infinity)
        }
    }

    var importSheet: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Dán config WireGuard (.conf) của Windscribe/Proton. Nhập một lần cho mỗi bang, sau đó chạm bang là tự kết nối.")
                    .font(.footnote).foregroundColor(.gray)
                TextEditor(text: $pasteText).frame(minHeight: 220).padding(10)
                    .background(Color.gray.opacity(0.07)).clipShape(RoundedRectangle(cornerRadius: 20))
                Button("Lưu và kết nối luôn") {
                    let st = importState ?? selected
                    let c = VPNConfig.parse(name: st?.label ?? "Config WireGuard", raw: pasteText,
                                            stateCode: st?.code ?? "", provider: "Khác")
                    configs.removeAll { $0.id == c.id }; configs.insert(c, at: 0); KeychainStore.save(configs)
                    showImport = false; pasteText = ""
                    Task { await vpn.connect(config: c, state: st) }
                }.font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(Kit.grad).clipShape(RoundedRectangle(cornerRadius: 20))
                Spacer()
            }.padding(22).navigationTitle("Nhập config")
        }
    }

    // Chạm bang = tự config + tự kết nối
    func tap(_ st: USState) {
        selected = st
        if let c = configs.first(where: { $0.matches(st) }) {
            notice = "Đang kết nối \(st.label) bằng config đã lưu…"
            Task { await vpn.connect(config: c, state: st) }
            return
        }
        busyState = st.code
        notice = "Đang tự tìm server Mỹ công khai còn sống cho \(st.label)…"
        Task {
            defer { busyState = nil }
            do {
                let c = try await AutoConfig.fetchUS(state: st)
                configs.insert(c, at: 0); KeychainStore.save(configs)
                notice = "Đã tự lấy config \(c.name). Đang gọi kết nối… Nếu iOS chặn, đó là giới hạn ký app/entitlement, không phải thiếu config."
                await vpn.connect(config: c, state: st)
            } catch {
                notice = "Chưa tự lấy được config công khai (\(error.localizedDescription)). Bạn có thể nhập config Windscribe một lần cho bang này, sau đó chạm là kết nối."
                importState = st; showImport = true
            }
        }
    }
}

// Tự lấy config từ danh sách server công khai VPN Gate (miễn phí, không tài khoản).
// Server thay đổi hằng ngày, chất lượng không đảm bảo như VPS riêng.
enum AutoConfig {
    struct Err: LocalizedError { var errorDescription: String? }
    static func fetchUS(state: USState) async throws -> VPNConfig {
        let url = URL(string: "https://www.vpngate.net/api/iphone/")!
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let text = String(data: data, encoding: .utf8) else { throw Err(errorDescription: "dữ liệu rỗng") }
        var best: (speed: Int, host: String, ip: String, ovpn: String)?
        for line in text.split(separator: "\n") {
            let f = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 15, f[6] == "US" else { continue }
            let speed = Int(f[4]) ?? 0
            if best == nil || speed > best!.speed { best = (speed, f[0], f[1], f[14]) }
        }
        guard let b = best, let raw = Data(base64Encoded: b.ovpn).flatMap({ String(data: $0, encoding: .utf8) })
        else { throw Err(errorDescription: "không có server Mỹ nào trong danh sách") }
        var c = VPNConfig.parse(name: "\(state.label) • \(b.host)", raw: raw, stateCode: state.code, provider: "VPN Gate (tự động)")
        c.endpoint = b.ip
        return c
    }
}
