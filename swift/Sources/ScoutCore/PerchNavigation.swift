import SwiftUI

/// Two tone pairs keep chips readable without relying on translucent material.
enum PerchBrand {
    static let lightInk: UInt32 = 0x00564A
    static let darkInk: UInt32 = 0x84E8CF
    static let lightChip: UInt32 = 0xD9F3EB
    static let darkChip: UInt32 = 0x183C37
    static let lightFill: UInt32 = 0x005F54
    static let darkFill: UInt32 = 0x167367

    static func color(_ rgb: UInt32) -> Color {
        Color(red: Double((rgb >> 16) & 255) / 255,
              green: Double((rgb >> 8) & 255) / 255,
              blue: Double(rgb & 255) / 255)
    }
}

public let perchAccentOptions = ["ocean", "blue", "teal", "green", "mint", "cyan", "indigo"]

public func perchAccentName(_ key: String) -> String {
    key == "ocean" ? "Evergreen" : key.capitalized
}

public func perchAppearanceScheme(_ appearance: String) -> ColorScheme? {
    switch appearance {
    case "system": return nil
    case "dark": return .dark
    default: return .light
    }
}

/// A neutral reading surface with separate primary and secondary text inks.
enum PerchBookPalette {
    static let paper: UInt32 = 0xFFFFFF
    static let ink: UInt32 = 0x202523
    static let secondaryInk: UInt32 = 0x495451
    static let rule: UInt32 = 0xDDE3E0
}

public var perchBookPaper: Color { PerchBrand.color(PerchBookPalette.paper) }
public var perchBookRule: Color { PerchBrand.color(PerchBookPalette.rule) }

/// "soft" is the historical key for the default appearance background.
public func perchUsesBookPaper(_ backdrop: String) -> Bool {
    backdrop != "deep" && backdrop != "midnight"
}

public extension View {
    /// Applies only to reading text, not tint, links or semantic status colors.
    func perchReadingText(secondary: Bool = false) -> some View {
        modifier(PerchReadingInk(secondary: secondary))
    }

    /// Hide the native List/ScrollView background in Light so the page color
    /// is visible. Dark keeps its original system surfaces.
    func perchReadingList(backdrop: String) -> some View {
        modifier(PerchReadingList(backdrop: backdrop))
    }
}

private struct PerchReadingInk: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let secondary: Bool

    func body(content: Content) -> some View {
        let lightInk = PerchBrand.color(secondary ? PerchBookPalette.secondaryInk : PerchBookPalette.ink)
        content.foregroundStyle(scheme == .light ? lightInk : (secondary ? Color.secondary : Color.primary))
    }
}

private struct PerchReadingList: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let backdrop: String

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(scheme == .light ? .hidden : .automatic)
            .background {
                if scheme == .light {
                    if perchUsesBookPaper(backdrop) {
                        perchBookPaper.ignoresSafeArea()
                    } else {
                        LinearGradient(colors: perchLightBackdrop(backdrop),
                                       startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                    }
                }
            }
    }
}

/// Quiet light canvases keep chrome and cards distinct without coloring text.
public func perchLightBackdrop(_ backdrop: String) -> [Color] {
    let shades: [UInt32]
    switch backdrop {
    case "midnight": shades = [0xF9FAFB, 0xEEF1F4]
    case "deep": shades = [0xF5FAFC, 0xE6F2F3]
    default: shades = [PerchBookPalette.paper, PerchBookPalette.paper]
    }
    return shades.map(PerchBrand.color)
}

public func appAccent(_ name: String, scheme: ColorScheme = .light) -> Color {
    switch name {
    case "blue": return .blue
    case "green": return .green
    case "teal": return .teal
    case "mint": return .mint
    case "cyan": return .cyan
    case "indigo": return .indigo
    default: return PerchBrand.color(scheme == .dark ? PerchBrand.darkInk : PerchBrand.lightInk)
    }
}

/// Prominent controls use a deeper evergreen fill than links and selection outlines.
public func perchProminentAccent(_ name: String, scheme: ColorScheme) -> Color {
    if name == "ocean" || !perchAccentOptions.contains(name) {
        return PerchBrand.color(scheme == .dark ? PerchBrand.darkFill : PerchBrand.lightFill)
    }
    return scheme == .light ? PerchBrand.color(perchLightActionAccentRGB(name)) : appAccent(name, scheme: scheme)
}

func perchLightActionAccentRGB(_ name: String) -> UInt32 {
    switch name {
    case "blue": return 0x225CB9
    case "teal": return 0x126A56
    case "green": return 0x367336
    case "mint": return 0x086F59
    case "cyan": return 0x196579
    case "indigo": return 0x4F51A0
    default: return PerchBrand.lightFill
    }
}

func perchLightApplicationStops(external: Bool) -> [UInt32] {
    external ? [0x7449B3, 0x503082] : [0x1369AB, 0x124579]
}

public func perchApplicationActionFill(external: Bool, scheme: ColorScheme) -> AnyShapeStyle {
    if scheme == .dark {
        let color = external ? Color(red: 0.43, green: 0.22, blue: 0.70) : Color(red: 0.04, green: 0.34, blue: 0.72)
        return AnyShapeStyle(color.gradient)
    }
    return AnyShapeStyle(LinearGradient(colors: perchLightApplicationStops(external: external).map(PerchBrand.color),
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
}

struct PerchResultFilterPalette {
    let ink: UInt32
    let fill: UInt32
    let outline: UInt32

    static func colors(active: Bool, dark: Bool) -> Self {
        switch (active, dark) {
        case (false, false): return Self(ink: 0x344844, fill: 0xF8FBFA, outline: 0x647F76)
        case (true, false): return Self(ink: 0x00564A, fill: 0xD9F3EB, outline: 0x2A7564)
        case (false, true): return Self(ink: 0xD5E6E2, fill: 0x172320, outline: 0x728981)
        case (true, true): return Self(ink: 0xA7F0DC, fill: 0x214C43, outline: 0x70BFA7)
        }
    }
}

/// The outline separates the filter from a card; symbol and weight changes
/// make the active state recognizable without having to distinguish colors.
public struct PerchResultFilterLabel: View {
    private let title: String
    private let active: Bool

    public init(_ title: String, active: Bool) {
        self.title = title
        self.active = active
    }

    public var body: some View {
        Label(title, systemImage: active
              ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
            .fontWeight(active ? .semibold : .regular)
            .perchResultFilterSurface(active: active)
    }
}

public extension View {
    func perchResultFilterSurface(active: Bool) -> some View {
        modifier(PerchResultFilterSurface(active: active))
    }
}

private struct PerchResultFilterSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let active: Bool

    func body(content: Content) -> some View {
        let colors = PerchResultFilterPalette.colors(active: active, dark: scheme == .dark)
        content
            .foregroundStyle(PerchBrand.color(colors.ink))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(PerchBrand.color(colors.fill), in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(PerchBrand.color(colors.outline), lineWidth: active ? 1.5 : 1)
                    .allowsHitTesting(false)
            }
    }
}

public struct PerchNewListingBadge: View {
    @Environment(\.colorScheme) private var scheme
    private let font: Font

    public init(font: Font = .caption2.bold()) { self.font = font }

    public var body: some View {
        let dark = scheme == .dark
        Label("NEW", systemImage: "sparkles")
            .font(font)
            .foregroundStyle(PerchBrand.color(dark ? PerchBrand.darkInk : PerchBrand.lightInk))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(PerchBrand.color(dark ? PerchBrand.darkChip : PerchBrand.lightChip), in: Capsule())
            .accessibilityLabel("New job")
    }
}

public extension PerchPage {
    internal var lightNavigationBadgeStops: [UInt32] {
        switch self {
        case .today: return [0xAD4519, 0x7C2B11]
        case .jobs: return [0x225CB9, 0x153A78]
        case .saved: return [0x008071, 0x00544B]
        case .sites: return [0x176D88, 0x104D62]
        case .companies: return [0x6652A2, 0x483471]
        case .add: return [0x62771D, 0x435609]
        case .applied: return [0x367336, 0x254F29]
        case .achievements: return [0x876010, 0x654806]
        case .history: return [0xA23946, 0x762332]
        case .check: return [0xA33B83, 0x762253]
        }
    }

    /// White icon marks retain contrast at both gradient endpoints.
    func navigationBadgeFill(scheme: ColorScheme) -> AnyShapeStyle {
        if scheme == .dark { return AnyShapeStyle(color.gradient) }
        return AnyShapeStyle(LinearGradient(colors: lightNavigationBadgeStops.map(PerchBrand.color),
                                            startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    var lightNavigationSelectionColor: Color {
        PerchBrand.color(lightNavigationBadgeStops[0])
    }

    /// Each page's feature color.
    var color: Color {
        switch self {
        case .today: return .orange
        case .jobs: return .blue
        case .saved: return .teal
        case .sites: return .cyan
        case .companies: return .indigo
        case .add: return .mint
        case .applied: return .green
        case .achievements: return .yellow
        case .history: return .orange
        case .check: return .pink
        }
    }
}

/// A colored circle with the company's initials (no logos, so no trademark issues).
public struct CompanyBadge: View {
    let name: String
    var size: CGFloat = 22
    public init(name: String, size: CGFloat = 22) {
        self.name = name
        self.size = size
    }
    public var body: some View {
        let words = name.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).prefix(2)
        let initials = words.map { String($0.prefix(1)).uppercased() }.joined()
        let hue = 0.30 + Double(abs(name.lowercased().unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 360 })) / 360 * 0.32   // greens to blues
        Text(initials.isEmpty ? "?" : initials)
            .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Color(hue: hue, saturation: 0.6, brightness: 0.85), Color(hue: hue, saturation: 0.75, brightness: 0.6)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
            #if os(macOS)
            .help(name)
            #endif
    }
}

/// Shared sidebar summary. Keep the exact count visible beyond the daily goal.
public struct PerchProgressSummary: View {
    private let today: Int, week: Int, goal: Int, streak: Int
    public init(today: Int, week: Int, goal: Int, streak: Int) {
        self.today = today
        self.week = week
        self.goal = goal
        self.streak = streak
    }
    public var body: some View {
        let met = goal > 0 && today >= goal
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.16), lineWidth: 4)
                if goal > 0 {
                    Circle().trim(from: 0, to: min(1, CGFloat(today) / CGFloat(max(1, goal))))
                        .stroke(AngularGradient(colors: [.teal, .mint, .green], center: .center),
                                style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                Image(systemName: met ? "checkmark" : goal > 0 ? "target" : "paperplane.fill")
                    .font(.callout.bold()).foregroundStyle(met ? Color.green : Color.teal)
            }.frame(width: 34, height: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(goal > 0 ? "\(today) of \(goal) today" : "\(today) today")
                    .font(.headline).monospacedDigit()
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Text("\(week) this week")
                        if streak > 1 { Label("\(streak)d", systemImage: "flame.fill").foregroundStyle(.orange) }
                    }
                    VStack(alignment: .leading) {
                        Text("\(week) this week")
                        if streak > 1 { Text("\(streak)-day streak").foregroundStyle(.orange) }
                    }
                }.font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }.accessibilityElement(children: .ignore)
            .accessibilityLabel("Applications")
            .accessibilityValue("\(today) today, daily goal \(goal), \(week) this week, \(streak)-day streak")
    }
}

public struct TodayAchievementCard: View {
    let badges: [Achievement]
    @AppStorage("jobperch.focusBadge") private var focus = ""
    public init(badges: [Achievement]) { self.badges = badges }
    public var body: some View {
        if let badge = todayAchievement(badges, focus: focus) {
            let earned = badge.unlocked != nil
            let pinned = badge.id == focus
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(earned ? "Goal achieved" : pinned ? "Your goal" : "Next achievement",
                          systemImage: earned ? "checkmark.seal.fill" : "trophy.fill")
                        .font(.subheadline.bold()).foregroundStyle(.teal)
                    Spacer()
                    Button(pinned ? (earned ? "Next goal" : "Unpin") : "Set goal") {
                        focus = pinned ? "" : badge.id
                    }.buttonStyle(.borderless)
                }
                Text(badge.name).font(.headline)
                Text(badge.desc).font(.subheadline).foregroundStyle(.secondary)
                if !earned {
                    HStack {
                        ProgressView(value: Double(min(badge.have, badge.goal)), total: Double(max(1, badge.goal)))
                        Text("\(badge.have) / \(badge.goal)").monospacedDigit().font(.caption.bold())
                    }
                }
            }.padding(.vertical, 4)
        }
    }
}
