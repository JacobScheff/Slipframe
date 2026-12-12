//
//  PlayHUDView.swift
//  Slipframe
//
//  World-anchored play / score panel fixed above the track.
//

import SwiftUI

struct PlayHUDView: View {
    @EnvironmentObject private var gameModel: GameModel
    /// Separate from `GameModel` so score/coin ticks do not invalidate RealityView.
    @EnvironmentObject private var stats: RunStats
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let neon = SlipframeUI.accent
    private let gold = SlipframeUI.reward

    var body: some View {
        VStack(spacing: 16) {
            if gameModel.isChoosingPortal {
                if gameModel.isTutorialRun {
                    Text("Lean into a lane to preview it. Stay there to choose it as the gate arrives.")
                        .font(.system(size: 16, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(neon)
                }
                if let option = stats.junctionFocus { junctionReadout(option) }
            } else if gameModel.isTutorialRun {
                HStack {
                    Text("PRACTICE").foregroundStyle(neon)
                    Spacer()
                    Text("\(stats.practiceTokens) tokens").foregroundStyle(gold)
                    Text("Flow +\(stats.flow)%")
                }
                .font(.system(size: 16, weight: .semibold, design: .monospaced))
            } else {
                runReadout
            }
            if gameModel.isPlaying, gameModel.isOffPlayfield,
               !gameModel.isChoosingPortal || gameModel.isTutorialRun {
                offTrackBanner
            }
            controls
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
        .frame(width: 460)
        .xenotechPanel(primary: neon, cornerRadius: 18)
        .opacity(centerHUDOpacity)
        .allowsHitTesting(centerHUDOpacity > 0 && (gameModel.isTutorialRun || !gameModel.isChoosingPortal))
        .onChange(of: reduceMotion, initial: true) { _, enabled in gameModel.reduceJunctionMotion = enabled }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: stats.junctionFocus != nil)
        .accessibilityHidden(centerHUDOpacity == 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: gameModel.isOffPlayfield)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: gameModel.isChoosingPortal)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: gameModel.isGameOverMenuVisible)
    }

    /// The existing score attachment stays above the choices and fades before passage.
    private func junctionReadout(_ option: RiftPortalOption) -> some View {
        let color: Color = option.risk == .stable ? .mint : (option.risk == .charged ? .orange : .red)
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(option.environment.displayName)
                    .font(.system(size: 20, weight: .bold))
                Spacer()
                HStack(spacing: 4) {
                    ForEach(1...3, id: \.self) { tier in
                        Image(systemName: "diamond.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(tier <= option.risk.difficultyMarkerCount ? color : Color.white.opacity(0.22))
                    }
                }.accessibilityHidden(true)
                Text(option.risk.choiceLabel)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(color)
            }
            if let modifier = option.modifier {
                HStack(spacing: 8) {
                    Image("Tutorial_\(modifier.junctionAsset)")
                        .resizable().scaledToFit().frame(width: 28, height: 28)
                        .accessibilityHidden(true)
                    Text(modifier.displayName).fontWeight(.semibold).foregroundStyle(gold)
                    Text(modifier.choiceEffect)
                }
                .font(.system(size: 15))
                .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No power-up").font(.system(size: 15)).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func medalProgress(_ id: EnvironmentID) -> some View {
        let goal = id.medalGoal
        let count = stats.medals.count(id)
        let rank = goal.rank(at: count)
        let target = goal.next(at: count)
        let previous = gameModel.medalBests[id] ?? 0
        let newRank = rank > goal.rank(at: previous)
        return HStack(spacing: 8) {
            MedalArt(biome: id, rank: rank, size: 28)
            Text(id.displayName).fontWeight(.semibold)
            Spacer(minLength: 0)
            if newRank {
                Image(systemName: "medal.fill").foregroundStyle(gold)
                    .accessibilityLabel("New medal")
            }
            Text(goal.activity).foregroundStyle(.secondary)
            Text(target.map { "\(count) / \($0)" } ?? "\(count) · Gold")
                .fontWeight(.semibold).monospacedDigit()
                .foregroundStyle(rank > 0 ? gold : neon)
        }
        .font(.system(size: 13))
        .accessibilityElement(children: .combine)
    }

    private var runReadout: some View {
        VStack(spacing: 16) {
            if gameModel.isGameOver {
                HStack {
                    Text("RUN COMPLETE")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .tracking(1.6)
                    Spacer()
                    if gameModel.lastPersonalBestUpdate?.scoreImproved == true {
                        Label("Personal best", systemImage: "trophy.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(gold)
                    }
                }
                .foregroundStyle(.secondary)
            }

            HStack(alignment: .center, spacing: 20) {
                compactMetric(title: "SCORE", value: stats.score.formatted(), accent: neon)
                Spacer(minLength: 0)
                Divider().frame(height: 38).opacity(0.3)
                compactMetric(title: "TOKENS", value: stats.coinsCollected.formatted(), accent: gold)
            }

            if !gameModel.isGameOver {
                if let id = stats.medals.active { medalProgress(id) }
                if let biomeHint = gameModel.biomeHint {
                    Text(biomeHint)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(neon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 10) {
                    Text("FLOW")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(neon)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.09))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [neon, stats.flow >= 80 ? gold : neon.opacity(0.72)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: proxy.size.width * CGFloat(min(100, max(0, stats.flow))) / 100)
                        }
                    }
                    .frame(height: 7)
                    Text("+\(stats.flow)%")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .frame(width: 48, alignment: .trailing)
                    Text("\(stats.liveMultiplier.formatted(.number.precision(.fractionLength(1...2))))× score")
                        .font(.system(size: 13, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(neon)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Flow bonus \(stats.flow) percent. Total score multiplier \(stats.liveMultiplier.formatted(.number.precision(.fractionLength(1...2))))")
            }

            if let modifier = stats.modifier, !gameModel.isGameOver {
                HStack(spacing: 8) {
                    RiftModifierIcon(modifier: modifier, accent: gold, size: 16)
                    Text(modifier.displayName)
                        .font(.system(size: 13, weight: .semibold))
                    Spacer(minLength: 0)
                    Text(activeModifierEffect(for: modifier))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }

            if gameModel.isGameOver {
                Divider().opacity(0.3)
                HStack(spacing: 20) {
                    resultMetric(label: "GRADE", value: performanceGrade, accent: gradeColor)
                    resultMetric(label: "BEST BONUS", value: "+\(stats.highestFlow)%", accent: neon)
                    resultMetric(label: "CLOSE SLIPS", value: "\(stats.nearMisses)", accent: gold)
                    resultMetric(label: "RIFTS", value: "\(stats.portalsCrossed)", accent: neon)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func resultMetric(label: String, value: String, accent: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: label == "GRADE" ? 28 : 20, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(accent)
            Text(label)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .tracking(0.3)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(value)")
    }

    private var performanceGrade: String {
        let mastery = stats.highestFlow + stats.nearMisses * 4 + stats.portalsCrossed * 10
        switch mastery {
        case 150...: return "S"
        case 100...: return "A"
        case 65...: return "B"
        case 30...: return "C"
        default: return "D"
        }
    }

    private var gradeColor: Color {
        performanceGrade == "S" || performanceGrade == "A" ? gold : neon
    }

    private func compactMetric(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(accent.opacity(0.85))
            Text(value)
                .font(.system(size: title == "SCORE" ? 38 : 28, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(value)")
    }

    private func activeModifierEffect(for modifier: RiftModifier) -> String {
        if modifier == .aegis, stats.shieldCharges == 0 {
            return "Shield spent"
        }
        return modifier.choiceEffect
    }

    private var centerHUDOpacity: Double {
        if !gameModel.isPlaying, !gameModel.isGameOver, !gameModel.isTutorialRun { return 0 }
        if gameModel.isGameOver, !gameModel.isGameOverMenuVisible { return 0 }
        if gameModel.isTutorialRun {
            return gameModel.tutorialLesson == .finish ? 0 : 1
        }
        if gameModel.isChoosingPortal { return stats.junctionFocus == nil ? 0 : 1 }
        return 1
    }

    private var offTrackBanner: some View {
        HStack(spacing: 12) {
            LaneGlyph(accent: gold, lit: false)
            VStack(alignment: .leading, spacing: 2) {
                Text("Return to the track")
                    .font(.system(size: 18, weight: .bold, design: .default))
                    .foregroundStyle(gold)
                Text("Obstacles and music wind down until you step back in.")
                    .font(.system(size: 13, weight: .medium, design: .default))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(gold.opacity(0.12))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(gold.opacity(0.45), lineWidth: 1)
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
        .accessibilityLabel("Return to the track. Obstacles and music wind down until you step back in.")
    }

    @ViewBuilder
    private var controls: some View {
        if gameModel.isTutorialRun {
            if gameModel.isPlaying {
                Button {
                    gameModel.skipTutorial()
                } label: {
                    Label("Skip Tutorial", systemImage: "forward.end.fill")
                        .font(.system(size: 20, weight: .semibold, design: .default))
                        .frame(minWidth: 200)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            } else {
                Text("Clearing the track…")
                    .font(.system(size: 17, weight: .medium, design: .default))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    let model = GameModel()
    model.isPlaying = true
    model.stats.score = 12480
    model.stats.coinsCollected = 86
    model.stats.flow = 72
    return PlayHUDView()
        .environmentObject(model)
        .environmentObject(model.stats)
}
