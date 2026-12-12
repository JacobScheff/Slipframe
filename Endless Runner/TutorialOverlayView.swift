//
//  TutorialOverlayView.swift
//  Slipframe
//

import SwiftUI

struct TutorialOverlayView: View {
    @EnvironmentObject private var gameModel: GameModel
    @EnvironmentObject private var stats: RunStats
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let neon = SlipframeUI.accent
    private let gold = SlipframeUI.reward

    var body: some View {
        ZStack {
            if let lesson = gameModel.tutorialLesson {
                switch lesson {
                case .crossing:
                    // The fixed HUD follows the highlighted gate during the approach.
                    EmptyView()
                default:
                    VStack(alignment: .leading, spacing: 12) {
                        chapter(lesson)
                        coaching(lesson)
                    }
                    .padding(.horizontal, 26)
                    .padding(.vertical, 20)
                    .frame(width: 670, alignment: .leading)
                    .xenotechPanel(primary: lesson == .finish ? gold : neon, cornerRadius: 24)
                    .id(lesson)
                    .transition(.opacity)
                }
            }
        }
        .frame(width: 670)
        .frame(minHeight: 240)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: gameModel.tutorialLesson)
        .allowsHitTesting(false)
    }

    private func chapter(_ lesson: TutorialLesson) -> some View {
        HStack(spacing: 7) {
            Text("RIFT TRAINING   /   0\(lesson.chapter) OF 06")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(neon)
            Spacer()
            ForEach(1...6, id: \.self) { step in
                Capsule()
                    .fill(step <= lesson.chapter ? neon : Color.white.opacity(0.15))
                    .frame(width: step == lesson.chapter ? 40 : 20, height: 5)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func coaching(_ lesson: TutorialLesson) -> some View {
        switch lesson {
        case .reach:
            tip("Catch three tokens", "Touch gold with either hand. This is practice, so a hit won’t end your run.", art: "token")
        case .dodge:
            tip("Follow the gold", "Move sideways into a clear lane. Keep your head and hands clear of the wall.", symbol: "arrow.left.and.right")
        case .bonus:
            tip("Build Flow", "Catches and close dodges boost your score multiplier. Watch Flow fade between catches.", symbol: "waveform.path.ecg")
        case .duck:
            tip("Get under the ceiling", "Lower your head and both hands. Stay low until the slab passes.", symbol: "arrow.down.to.line")
        case .rise:
            tip("Lift over the hurdle", "Rise about 4 cm as the bar reaches you. Try lifting your heels.", symbol: "arrow.up.to.line")
        case .readGates:
            tip("Three paths in Normal", "When a song ends, choose your next biome. More lit diamonds mean harder patterns and more points.", art: "crossing")
        case .powerups(let crossing):
            powerups(crossing)
        case .crossing:
            EmptyView()
        case .trial:
            if let option = gameModel.tutorialDestination, let power = option.modifier {
                tip("\(option.environment.displayName)  ·  \(power.displayName)",
                    challenge(power), art: power.junctionAsset)
            }
        case .crystals, .merge:
            crystalTip(lesson)
        case .practice:
            tip("Pick your own levels", "Loop repeats one biome. Playlist shuffles your picks. Choose a start or leave it random.", symbol: "square.stack.3d.up.fill")
        case .modes:
            tip("Choose your next run", "Daily gives everyone the same course. For branching paths and power-ups, start Normal.", art: "crossing")
        case .finish:
            tip("Two crossings complete", "\(stats.practiceTokens) practice tokens. Find all six power-ups in Normal’s Portal field guide.", art: "token")
        }
    }

    @ViewBuilder
    private func crystalTip(_ lesson: TutorialLesson) -> some View {
        switch stats.practiceGrip {
        case .empty:
            if lesson == .crystals {
                tip("Catch one of each", "Return to center. Close one hand around blue and the other around red.", art: "merge")
            } else {
                tip("Fuse a pair", "Hold one color in each fist. Bring them close together for five tokens.", art: "merge")
            }
        case .missingRed:
            tip("Blue secured", "Keep that fist closed. Catch red with your free hand.", art: "merge")
        case .missingBlue:
            tip("Red secured", "Keep that fist closed. Catch blue with your free hand.", art: "merge")
        case .duplicate:
            tip("Two of the same color", "Open one hand to drop a half, then catch the other color.", art: "merge")
        case .ready:
            tip("Bring your fists close", "Keep both hands closed until the two halves fuse.", art: "merge")
        case .fused:
            tip("Crystal fused  ·  +5 tokens", "Try another pair. Only different colors fuse.", art: "merge")
        }
    }

    private func tip(_ title: String, _ detail: String, art: String? = nil, symbol: String = "") -> some View {
        HStack(spacing: 22) {
            Group {
                if let art {
                    Image("Tutorial_\(art)").resizable().scaledToFit()
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 49, weight: .semibold))
                        .foregroundStyle(neon)
                }
            }
            .frame(width: 108, height: 108)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(size: 27, weight: .bold))
                Text(detail)
                    .font(.system(size: 21))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func powerups(_ crossing: TutorialCrossing) -> some View {
        let options = crossing.options
        return VStack(alignment: .leading, spacing: 12) {
            Text(crossing == .first
                 ? "Each lower badge grants a power for one biome. No badge means no power."
                 : "Your next gate replaces your power. Choose again.")
                .font(.system(size: 21, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 12) {
                ForEach(options.indices, id: \.self) { index in
                    if let power = options[index].modifier {
                        VStack(spacing: 3) {
                            Image("Tutorial_\(power.junctionAsset)")
                                .resizable().scaledToFit()
                                .frame(width: 58, height: 58)
                                .accessibilityHidden(true)
                            Text(power.displayName)
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(gold)
                            Text(power.choiceEffect)
                                .font(.system(size: 16))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func challenge(_ power: RiftModifier) -> String {
        switch power {
        case .tokenSurge: return "Sweep up a chain of three. Each token counts twice."
        case .aegis:
            return stats.shieldCharges > 0
                ? "Watch for faint walls. Your shield blocks one hit, then halves Flow."
                : "Shield spent. Follow the faint edges to find a gap."
        case .magnet: return "Wind shifts the walls. Track the gap and reach for tokens from 16 cm farther away."
        case .closeCall: return "Faint walls still count. Close dodges earn double rewards across a wider gap."
        case .overdrive: return "Duck for low tokens. You gain Flow faster and score 25% more in a real run."
        case .bonusBank: return "Rise over the bars and catch tokens between them. Flow drains half as fast."
        }
    }
}

#Preview {
    let model = GameModel()
    model.tutorialLesson = .powerups(.first)
    return TutorialOverlayView()
        .environmentObject(model)
        .environmentObject(model.stats)
}
