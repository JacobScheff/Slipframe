//
//  TutorialScript.swift
//  Slipframe
//

import Foundation

enum TutorialMusic {
    static let cue = "tutorial"
    static let silenceAt: Float = 171
}

/// The previews, gates and post-crossing lessons share the same lane order.
enum TutorialCrossing: CaseIterable, Hashable {
    case first, second

    var options: [RiftPortalOption] {
        switch self {
        case .first:
            return [
                .init(environment: .emberRun, risk: .charged, modifier: .tokenSurge),
                .init(environment: .ghostGlass, risk: .stable, modifier: .aegis),
                .init(environment: .stormPass, risk: .unstable, modifier: .magnet)
            ]
        case .second:
            return [
                .init(environment: .ghostGlass, risk: .unstable, modifier: .closeCall),
                .init(environment: .lowCrawl, risk: .stable, modifier: .overdrive),
                .init(environment: .summitStep, risk: .charged, modifier: .bonusBank)
            ]
        }
    }
}

enum TutorialLesson: Hashable {
    case reach, dodge, bonus, duck, rise
    case readGates, powerups(TutorialCrossing), crossing(TutorialCrossing)
    case trial(TutorialCrossing)
    case crystals, merge, practice, modes, finish

    var environment: EnvironmentID? {
        switch self {
        case .reach: return .emberRun
        case .duck: return .lowCrawl
        case .rise: return .summitStep
        case .crystals: return .crystalCave
        case .practice: return .emberRun
        default: return nil
        }
    }

    var chapter: Int {
        switch self {
        case .reach, .dodge, .bonus: return 1
        case .duck, .rise: return 2
        case .readGates, .powerups(.first), .crossing(.first), .trial(.first): return 3
        case .crystals, .merge: return 4
        case .powerups(.second), .crossing(.second), .trial(.second): return 5
        case .practice, .modes, .finish: return 6
        }
    }
}

struct TutorialSection: Equatable {
    let start: Float
    let lesson: TutorialLesson
}

enum TutorialCatalog {
    /// Seconds on the continuous master. Each crossing includes the complete gate
    /// approach and passage, with the overlay out of the player's sight line.
    static let sections: [TutorialSection] = [
        .init(start: 0, lesson: .reach),
        .init(start: 8, lesson: .dodge),
        .init(start: 17, lesson: .bonus),
        .init(start: 26, lesson: .duck),
        .init(start: 42, lesson: .rise),
        .init(start: 56, lesson: .readGates),
        .init(start: 64, lesson: .powerups(.first)),
        .init(start: 72, lesson: .crossing(.first)),
        .init(start: 83, lesson: .trial(.first)),
        .init(start: 101, lesson: .crystals),
        .init(start: 109, lesson: .merge),
        .init(start: 120, lesson: .powerups(.second)),
        .init(start: 129, lesson: .crossing(.second)),
        .init(start: 140, lesson: .trial(.second)),
        .init(start: 156, lesson: .practice),
        .init(start: 164, lesson: .modes),
        .init(start: TutorialMusic.silenceAt, lesson: .finish)
    ]
    static let finishAt = TutorialMusic.silenceAt + 5
}

/// Scripted rows use the same collisions, pickups and effects as a scored run.
enum TutorialBeat: Equatable {
    case token, leftGap, rightGap, duck, rise, blue, red
    case trial(Int)
}

/// Show the next gesture based on what the player actually has in hand.
enum TutorialGrip: Equatable {
    case empty, missingBlue, missingRed, duplicate, ready, fused

    func updating(left: CrystalHalfType?, right: CrystalHalfType?) -> TutorialGrip {
        switch (left, right) {
        case (nil, nil): return self == .fused ? .fused : .empty
        case (.some(let half), nil), (nil, .some(let half)):
            return half == .red ? .missingBlue : .missingRed
        case (.some(let a), .some(let b)):
            return CrystalCombine.canMerge(left: a, right: b) ? .ready : .duplicate
        }
    }
}
