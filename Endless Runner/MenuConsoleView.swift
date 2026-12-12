//
//  MenuConsoleView.swift
//  Slipframe
//
//  Centered ready-state console: Play / Scores / Settings tabs facing the player.
//

import SwiftUI

enum MenuConsoleTab: String, CaseIterable, Identifiable {
    case play
    case medals
    case scores
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .play: return "Play"
        case .medals: return "Medals"
        case .scores: return "Scores"
        case .settings: return "Settings"
        }
    }

    var symbolName: String {
        switch self {
        case .play: return "play.square.fill"
        case .medals: return "medal.fill"
        case .scores: return "flag.checkered"
        case .settings: return "slider.horizontal.3"
        }
    }
}

struct MenuConsoleView: View {
    @EnvironmentObject private var gameModel: GameModel
    @State private var tab: MenuConsoleTab = .play
    @State private var contentHeight: CGFloat = 360
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let neon = SlipframeUI.accent
    private let gold = SlipframeUI.reward

    private var consoleWidth: CGFloat {
        if tab == .scores || tab == .medals { return 800 }
        if tab == .play, gameModel.playKind == .playlist || gameModel.playKind == .solo { return 800 }
        return 720
    }

    /// Keep the world-anchored console within a comfortable viewing envelope.
    /// Longer guides and rankings can scroll after the panel reaches this limit.
    private var viewportHeight: CGFloat {
        min(max(contentHeight, 220), tab == .play ? 660 : 720)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 28)
                .padding(.top, 26)
                .padding(.bottom, 22)
            tabPicker
                .padding(.horizontal, 28)
                .padding(.bottom, 18)
            Divider().overlay(SlipframeUI.hairline)

            ScrollView {
                Group {
                    switch tab {
                    case .play:
                        LevelSelectView()
                    case .medals:
                        MedalCollection { id in
                            gameModel.soloEnvironment = id
                            gameModel.playKind = .solo
                            tab = .play
                        }
                    case .scores:
                        LeaderboardPanelView()
                    case .settings:
                        settingsBody
                    }
                }
                .padding(28)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    ceil(proxy.size.height)
                } action: { height in
                    contentHeight = height
                }
            }
            .frame(height: viewportHeight)
            .contentShape(Rectangle())
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.visible)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewportHeight)
            .id(tab)

            if tab == .play {
                launchBar
            }
        }
        .frame(width: consoleWidth, alignment: .top)
        .xenotechPanel(primary: neon, cornerRadius: 22)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: consoleWidth)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: tab)
    }

    private var header: some View {
        HStack(spacing: 14) {
            RiftGlyph(accent: neon, size: 32)
            Text("SLIPFRAME")
                .font(.system(size: 25, weight: .semibold))
                .tracking(4)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
        }
    }

    private var tabPicker: some View {
        HStack(spacing: 6) {
            ForEach(MenuConsoleTab.allCases) { item in
                let selected = tab == item
                Button {
                    tab = item
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: item.symbolName)
                            .font(.system(size: 16, weight: .semibold))
                            .symbolRenderingMode(.hierarchical)
                        Text(item.title)
                            .font(.system(size: 16, weight: selected ? .semibold : .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(ConsoleSelectionStyle(selected: selected))
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var launchBar: some View {
        VStack(spacing: 0) {
            Divider().overlay(SlipframeUI.hairline)
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(gameModel.canStartRun ? "READY TO RUN" : "BUILD YOUR PLAYLIST")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(gameModel.canStartRun ? neon : gold)
                    Text(gameModel.canStartRun ? gameModel.resolvedPlayMode.displayLabel : "Select at least one biome above.")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button {
                    gameModel.startRun()
                } label: {
                    Label(gameModel.isGameOver && gameModel.playKind != .solo ? "Run again" : "Start run", systemImage: "play.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(minWidth: 142, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .tint(neon)
                .controlSize(.large)
                .disabled(!gameModel.canStartRun || gameModel.isPlaying)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
        }
    }

    private var settingsBody: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Display & comfort")
                    .font(.system(size: 23, weight: .semibold))
                Text("Keep your view comfortable while you play.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .center, spacing: 16) {
                LaneGlyph(accent: neon, lit: gameModel.showsTrack)
                    .scaleEffect(1.15)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Floor track")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Show the three lanes beneath you. Hiding them keeps the same play area.")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Toggle("Show track", isOn: $gameModel.showsTrack)
                    .labelsHidden()
                    .tint(neon)
                    .disabled(gameModel.isPlaying)
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(SlipframeUI.inset)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(SlipframeUI.hairline, lineWidth: 1)
            }

            HStack(spacing: 10) {
                Image(systemName: "figure.walk")
                    .foregroundStyle(gold)
                Text("Need a breather? Step outside the play area to slow the stream. Step back in when you’re ready.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Rendered from the reliefs in the Mastery scene. The three lamps below
/// each crest also show tier by count, including without color.
struct MedalArt: View {
    let biome: EnvironmentID
    let rank: Int
    let size: CGFloat

    var body: some View {
        Image("Medal_\(biome.rawValue)")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .saturation(rank == 0 ? 0.12 : 1)
            .opacity(rank == 0 ? 0.58 : 1)
            .shadow(color: rank == 3 ? SlipframeUI.reward.opacity(0.3) : .clear, radius: 6)
            .accessibilityHidden(true)
    }
}

private struct MedalCollection: View {
    @EnvironmentObject private var gameModel: GameModel
    @State private var selection: EnvironmentID?
    let chooseLoop: (EnvironmentID) -> Void
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
    private var selected: EnvironmentID {
        selection ?? gameModel.lastRunReport?.awards.first ?? gameModel.lastRunReport?.biome ?? gameModel.soloEnvironment
    }
    private var unlocked: Int {
        EnvironmentID.allCases.filter { rank($0) > 0 }.count
    }

    private func rank(_ id: EnvironmentID) -> Int {
        id.medalGoal.rank(at: gameModel.medalBests[id] ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Biome medals").font(.system(size: 23, weight: .semibold))
                Spacer()
                Text("\(unlocked) / \(EnvironmentID.allCases.count) earned")
                    .monospacedDigit().foregroundStyle(SlipframeUI.accent)
            }
            Text("Hit each target in a single run. Returning to a biome continues its count. Your best stays on this device.")
                .font(.system(size: 14)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(EnvironmentID.allCases) { id in tile(id) }
            }
            detail(selected)
        }
    }

    private func tile(_ id: EnvironmentID) -> some View {
        let tier = rank(id)
        return Button {
            selection = id
        } label: {
            VStack(spacing: 5) {
                MedalArt(biome: id, rank: tier, size: 76)
                Text(id.displayName).font(.system(size: 14, weight: .semibold))
                HStack(spacing: 5) {
                    ForEach(1...3, id: \.self) { step in
                        Capsule()
                            .fill(step <= tier ? SlipframeUI.reward : Color.white.opacity(0.17))
                            .frame(width: 19, height: 4)
                    }
                }
                .padding(.vertical, 3)
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ConsoleSelectionStyle(selected: id == selected))
        .accessibilityLabel("\(id.displayName), \(MedalGoal.titles[tier])")
        .accessibilityAddTraits(id == selected ? .isSelected : [])
    }

    private func detail(_ id: EnvironmentID) -> some View {
        let goal = id.medalGoal
        let count = gameModel.medalBests[id] ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(id.displayName).font(.system(size: 20, weight: .semibold))
                    Text("\(goal.activity)  ·  Best \(count)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(SlipframeUI.accent)
                }
                Spacer()
                Button {
                    chooseLoop(id)
                } label: {
                    Label("Set up Loop", systemImage: "repeat")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.bordered)
                .disabled(gameModel.isPlaying)
                .accessibilityLabel("Set up \(id.displayName) in Loop mode")
            }
            Text(goal.instructions)
                .font(.system(size: 14)).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                ForEach(1...3, id: \.self) { tier in
                    let target = goal.thresholds[tier - 1]
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 5) {
                            Image(systemName: count >= target ? "checkmark.circle.fill" : "circle")
                            Text(MedalGoal.titles[tier])
                            Spacer()
                            Text("\(target)").monospacedDigit()
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(count >= target ? SlipframeUI.reward : Color.white.opacity(0.82))
                        ProgressView(value: Double(min(count, target)), total: Double(target))
                            .tint(count >= target ? SlipframeUI.reward : SlipframeUI.accent)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(MedalGoal.titles[tier]), \(min(count, target)) of \(target)")
                }
            }
        }
        .padding(18)
        .background {
            GeometryReader { box in
                Image("Biome_\(id.rawValue)")
                    .resizable().scaledToFill()
                    .frame(width: box.size.width, height: box.size.height)
                    .clipped()
                    .overlay(LinearGradient(colors: [.black.opacity(0.86), .black.opacity(0.68)],
                                            startPoint: .leading, endPoint: .trailing))
                    .accessibilityHidden(true)
            }
            .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    let model = GameModel()
    return MenuConsoleView()
        .environmentObject(model)
        .environmentObject(model.personalBests)
        .environmentObject(model.gameCenter)
}

#Preview("Playlist setup") {
    let model = GameModel(defaults: UserDefaults(suiteName: "preview.console.playlist"))
    model.hasCompletedTutorial = true
    model.playKind = .playlist
    return MenuConsoleView()
        .environmentObject(model)
        .environmentObject(model.personalBests)
        .environmentObject(model.gameCenter)
}

#Preview("Empty playlist") {
    let model = GameModel(defaults: UserDefaults(suiteName: "preview.console.empty"))
    model.hasCompletedTutorial = true
    model.playKind = .playlist
    model.playlistEnvironments = []
    return MenuConsoleView()
        .environmentObject(model)
        .environmentObject(model.personalBests)
        .environmentObject(model.gameCenter)
}

#Preview("Daily challenge") {
    let model = GameModel(defaults: UserDefaults(suiteName: "preview.console.daily"))
    model.hasCompletedTutorial = true
    model.playKind = .daily
    return MenuConsoleView()
        .environmentObject(model)
        .environmentObject(model.personalBests)
        .environmentObject(model.gameCenter)
}
