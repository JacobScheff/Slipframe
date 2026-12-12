//
//  TutorialDirector.swift
//  Slipframe
//

import Foundation

struct TutorialFrame {
    let lesson: TutorialLesson
    let didEnterSection: Bool
    let beat: TutorialBeat?
    let shouldFinish: Bool
}

/// Driven by the same scaled time as the music and portals. No lesson waits
/// for tracking, a successful pickup or a specific lane choice.
@MainActor
final class TutorialDirector {
    private(set) var elapsed: Float = 0
    private(set) var isActive = false
    private var index = 0
    private var rows: [(time: Float, beat: TutorialBeat)] = []
    private var nextRow = 0

    var currentLesson: TutorialLesson { TutorialCatalog.sections[index].lesson }

    func begin() {
        isActive = true
        elapsed = 0
        index = 0
        schedule(risk: .stable)
    }

    func stop() {
        isActive = false
        rows.removeAll()
    }

    func update(deltaTime: Float, risk: RiftRisk = .stable) -> TutorialFrame {
        guard isActive else {
            return TutorialFrame(lesson: currentLesson, didEnterSection: false, beat: nil, shouldFinish: false)
        }
        elapsed += max(0, deltaTime)
        let sections = TutorialCatalog.sections
        let previous = index
        while index + 1 < sections.count, sections[index + 1].start <= elapsed {
            index += 1
        }
        if previous != index { schedule(risk: risk) }

        var beat: TutorialBeat?
        let localTime = elapsed - sections[index].start
        if nextRow < rows.count, localTime >= rows[nextRow].time {
            beat = rows[nextRow].beat
            nextRow += 1
        }
        let finished = elapsed >= TutorialCatalog.finishAt
        if finished { stop() }
        return TutorialFrame(lesson: currentLesson, didEnterSection: previous != index,
                             beat: beat, shouldFinish: finished)
    }

    private func schedule(risk: RiftRisk) {
        nextRow = 0
        switch currentLesson {
        case .reach:
            rows = [(0.4, .token), (1.9, .token), (3.3, .token)]
        case .dodge:
            rows = [(0.2, .leftGap), (3.6, .rightGap)]
        case .bonus:
            rows = [(0, .token), (2.1, .leftGap), (4.1, .rightGap)]
        case .duck:
            rows = [(0.5, .duck), (4.4, .duck), (8.3, .duck), (11.2, .duck)]
        case .rise:
            rows = [(0.6, .rise), (4.7, .rise), (8.8, .rise)]
        case .crystals:
            rows = [(0.2, .blue), (2.9, .red), (6, .blue)]
        case .merge:
            rows = [(0.6, .red), (3.5, .blue), (6.2, .red)]
        case .trial:
            // Denser patterns at higher risk, same travel speed. Leave enough
            // runway for the last chain to clear before the next briefing.
            let sections = TutorialCatalog.sections
            let duration = sections[index + 1].start - sections[index].start
            let spacing = 2.4 * risk.spawnGapScale
            rows = []
            var time: Float = 0.5
            while time < duration - 5 {
                rows.append((time, .trial(rows.count)))
                time += spacing
            }
        default:
            rows = []
        }
    }
}
