// Blender-authored visuals. Editable source: Art/Blender/Slipframe_ArtSource.blend.
import RealityKit
import UIKit
import simd

struct RiftMoteComponent: Component, Codable {
    var basePosition: SIMD3<Float>
    var phase: Float
    var radius: Float
    var falling: Bool = false

    func sample(at time: Float) -> (offset: SIMD3<Float>, opacity: Float) {
        if falling {
            let cycle = (time * 0.55 + phase).truncatingRemainder(dividingBy: 1)
            // Fade out at the wrap so a raindrop never visibly jumps upward.
            let opacity = min(1, min(cycle, 1 - cycle) * 8) * 0.7
            return (SIMD3(cycle * 0.24, 0.6 - cycle * 1.2, 0), opacity)
        }
        let t = time * 0.5 + phase
        return (SIMD3(sin(t) * radius, cos(t * 0.7) * radius * 0.6,
                      sin(t * 0.5) * radius * 0.4), 1)
    }
}


// Shared timing for the preview, runtime and motion tests. Distances are metres.
enum JunctionMotion {
    static func ramp(_ value: Float, _ lo: Float, _ hi: Float) -> Float {
        let u = min(1, max(0, (value - lo) / (hi - lo)))
        return u * u * (3 - 2 * u)
    }

    static var commit: Float { RiftJunctionRules.choiceSeconds - RiftJunctionRules.commitLeadSeconds }

    static func depth(elapsed: Float, origin: Float, head: Float) -> Float {
        // Same slope on either side of commitment. Cross the eye plane halfway
        // through the effect, including in rooms with a short track.
        let passage = commit + 0.5 * RiftJunctionRules.crossingSeconds
        return origin + (head - origin) * (elapsed / passage)
    }

    static func envelope(_ t: Float) -> Float {
        ramp(t, 0, 0.19) * (1 - ramp(t, 0.64, 1))
    }

    struct Cue {
        var offset = SIMD3<Float>.zero
        var opacity: Float = 1
    }

    static func cue(_ modifier: RiftModifier, part: Int, phase p: Float) -> Cue {
        let sweep = ramp(p, 0.12, 0.72)
        let rest = ramp(p, 0.78, 0.99)
        let travel = sweep - rest
        var cue = Cue()
        switch modifier {
        case .tokenSurge:
            cue.offset.x = (part == 0 ? 0.086 : -0.086) * (1 - travel)
            cue.offset.y = 0.066 * (1 - travel)
            cue.opacity = 0.08 + 0.92 * travel
        case .aegis:
            if part == 0 {
                cue.offset.y = 0.068 * (1 - ramp(p, 0.12, 0.44))
                cue.opacity = ramp(p, 0.08, 0.19) * (1 - ramp(p, 0.4, 0.47))
            } else {
                cue.opacity = ramp(p, 0.42, 0.5) * (1 - ramp(p, 0.52, 0.76))
            }
        case .overdrive:
            let start = Float(part) * 0.15
            cue.opacity = 0.22 + 0.78 * (ramp(p, start, start + 0.14) - rest)
        case .magnet:
            cue.offset.y = 0.043 - 0.078 * travel
            cue.offset.x = (part == 0 ? 0.034 : (part == 1 ? -0.034 : 0)) * travel
        case .closeCall:
            let pass = ramp(p, 0.08, 0.69)
            if part == 0 {
                cue.offset = SIMD3(0.047 * sin(Float.pi * pass), -0.102 + 0.205 * pass, 0)
                cue.opacity = 1 - ramp(p, 0.75, 0.95)
                cue.opacity *= ramp(p, 0, 0.07)
            } else {
                cue.opacity = ramp(p, 0.32, 0.43) * (1 - ramp(p, 0.59, 0.84))
                if part == 2 { cue.offset.y = 0.041 * ramp(p, 0.33, 0.81) }
            }
        case .bonusBank:
            let start = 0.22 + Float(part) * 0.21
            cue.opacity = 1 - 0.82 * (ramp(p, start, start + 0.09) - rest)
        }
        return cue
    }
}

// Only the small, tagged meshes animate. No imported hierarchies are searched
// during a frame and the view through the opening remains a live portal.
@MainActor
final class JunctionSignals {
    let focus: Entity
    let meter: Entity
    let badge: Entity?
    let option: RiftPortalOption
    private var parts: [(node: Entity, home: SIMD3<Float>, index: Int)] = []

    init(gate: Entity, option: RiftPortalOption) {
        self.option = option
        focus = gate.children.first { $0.name == "junctionFocus" } ?? Entity()
        meter = gate.children.first { $0.name == "junctionDifficultyMarkers" } ?? Entity()
        badge = gate.children.first { $0.name == "junctionModifierGlyph" }
        if let badge {
            for node in BiomeAssetCatalog.models(in: badge) {
                for i in 0..<3 where BiomeAssetCatalog.hasRole(node, "fx\(i)") {
                    parts.append((node, node.position, i))
                }
            }
        }
    }

    func update(time: Float, distance: Float, active: Bool, reduced: Bool) {
        // Clear all signs before they can fill the player's field of view.
        let visibility = JunctionMotion.ramp(distance, 1.04, 1.85)
        let pulse: Float = active && !reduced ? 0.5 + 0.5 * sin(time * 3.3) : 0
        let visible = visibility > 0
        meter.isEnabled = visible
        badge?.isEnabled = visible
        focus.isEnabled = visible && active
        guard visible else { return }
        let fade = OpacityComponent(opacity: visibility)
        meter.components.set(fade)
        badge?.components.set(fade)
        if active { focus.components.set(fade) }
        focus.scale = SIMD3(repeating: 1 + pulse * 0.022)
        badge?.scale = SIMD3(repeating: active ? 1.05 + pulse * 0.04 : 1)
        guard let modifier = option.modifier else { return }
        let period: Float = modifier == .bonusBank ? 3.0 : 2.0
        let phase = (time / period).truncatingRemainder(dividingBy: 1)
        for part in parts {
            let cue = JunctionMotion.cue(modifier, part: part.index, phase: reduced ? 0.57 : phase)
            part.node.position = part.home + cue.offset
            part.node.components.set(OpacityComponent(opacity: cue.opacity))
        }
    }
}

@MainActor
final class JunctionPassage {
    let root = Entity()
    let streaks: Entity
    let waves: [Entity]

    init() {
        streaks = BiomeAssetCatalog.clone("junction_streaks") ?? Entity()
        waves = (0..<4).compactMap { _ in BiomeAssetCatalog.clone("junction_wave") }
        root.name = "junctionWake"
        root.addChild(streaks)
        for wave in waves { root.addChild(wave) }
        root.isEnabled = false
    }

    func lock(to color: UIColor) {
        let ice = EnvironmentMaterials.lerpColor(color, .white, 0.48)
        BiomeAssetCatalog.tint(root, role: "beam", color: color)
        BiomeAssetCatalog.tint(root, role: "spark", color: ice)
    }

    func sample(_ t: Float, eye: SIMD3<Float>, reduced: Bool) {
        let gain = JunctionMotion.envelope(t)
        root.isEnabled = gain > 0
        guard root.isEnabled else { return }
        // The far wave releases down the track. Three closer wavefronts pass
        // around the viewer. The camera and the destination geometry stay fixed.
        root.position = eye
        for (i, wave) in waves.enumerated() {
            let far = i == 0
            wave.isEnabled = far || !reduced
            if !wave.isEnabled { continue }
            let phase = far ? JunctionMotion.ramp(t, 0.36, 1)
                : JunctionMotion.ramp(t, 0.06 + 0.115 * Float(i), 0.56 + 0.115 * Float(i))
            let depth: Float = reduced ? 2.5 : (far ? 1.35 + 4.7 * phase : 3.65 - 3.27 * phase)
            let radius: Float = reduced ? 1.56 : (far ? 0.88 + 1.05 * phase : 0.92 + 0.26 * phase)
            wave.position = SIMD3(-eye.x * phase * (far && !reduced ? 0.77 : 0), 0, -depth)
            wave.scale = SIMD3(radius, radius * 1.14, 1)
            let sense: Float = i.isMultiple(of: 2) ? 1 : -1
            wave.orientation = simd_quatf(angle: reduced ? 0 : sense * (0.22 * Float(i) + phase * 0.44), axis: SIMD3(0, 0, 1))
            let fade: Float = far ? 1 : JunctionMotion.ramp(phase, 0, 0.2) * (1 - JunctionMotion.ramp(phase, 0.76, 1))
            wave.components.set(OpacityComponent(opacity: gain * fade * (reduced ? 0.25 : 0.84)))
        }
        streaks.isEnabled = !reduced
        if !reduced {
            streaks.position.z = -3.56 + 1.78 * t
            streaks.scale = SIMD3(1.28, 1.41, 1.46)
            streaks.orientation = simd_quatf(angle: t * 0.16, axis: SIMD3(0, 0, 1))
            streaks.components.set(OpacityComponent(opacity: gain * 0.83))
        }
    }
}

// MARK: - Coin biome tint

/// Spawn-time Data Token colors per biome. Ember Run keeps the polished gold;
/// other biomes shift to `EnvironmentPalette.coinTint`.
enum GameCoinTint {
    struct Colors: Equatable {
        var base: TintColor
        var hot: TintColor
        /// Ember keeps an unmultiplied face texture; other biomes tint the face.
        var tintsFaceTexture: Bool
    }

    /// Base + hot emissive colors for a coin spawned under `profile`.
    static func colors(for profile: EnvironmentProfile) -> (base: UIColor, hot: UIColor, tintsFaceTexture: Bool) {
        let tints = tintColors(for: profile)
        return (
            EnvironmentMaterials.uiColor(tints.base),
            EnvironmentMaterials.uiColor(tints.hot),
            tints.tintsFaceTexture
        )
    }

    /// TintColor form for unit tests and callers that avoid UIKit.
    static func tintColors(for profile: EnvironmentProfile) -> Colors {
        // Ember keeps GamePalette gold (slightly different from palette.coinTint).
        if profile.id == .emberRun {
            return Colors(
                base: TintColor(r: 1.0, g: 0.78, b: 0.22, a: 1),
                hot: TintColor(r: 1.0, g: 0.92, b: 0.55, a: 1),
                tintsFaceTexture: false
            )
        }
        let base = profile.palette.coinTint
        let hot = base.mixed(toward: TintColor(r: 1, g: 1, b: 1, a: 1), t: 0.4)
        return Colors(base: base, hot: hot, tintsFaceTexture: true)
    }
}

// MARK: - Palette

enum GamePalette {
    /// Deep ink under the track — reads against passthrough without going pure black.
    static let trackInk = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1)
    /// Cool cyan neon — primary guide / portal accent.
    static let neonCyan = UIColor(red: 0.28, green: 0.93, blue: 1.0, alpha: 1)
    static let neonCyanSoft = UIColor(red: 0.28, green: 0.93, blue: 1.0, alpha: 0.55)
    static let neonCyanHot = UIColor(red: 0.75, green: 0.98, blue: 1.0, alpha: 1)
    /// Danger red for walls.
    static let hazardRed = UIColor(red: 0.98, green: 0.16, blue: 0.14, alpha: 1)
    static let hazardRedSoft = UIColor(red: 0.98, green: 0.22, blue: 0.18, alpha: 0.38)
    static let hazardEdge = UIColor(red: 1.0, green: 0.55, blue: 0.42, alpha: 1)
    /// Coin gold.
    static let coinGold = UIColor(red: 1.0, green: 0.78, blue: 0.22, alpha: 1)
    static let coinGoldHot = UIColor(red: 1.0, green: 0.92, blue: 0.55, alpha: 1)
    /// Stand-line warm cream.
    static let standCream = UIColor(red: 0.98, green: 0.93, blue: 0.78, alpha: 1)
    static let standAmber = UIColor(red: 1.0, green: 0.82, blue: 0.38, alpha: 1)
    /// Portal tunnel void.
    static let voidInk = UIColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 1)
    static let tunnelAccent = UIColor(red: 0.12, green: 0.45, blue: 0.62, alpha: 1)
    /// Alien/synthetic accent — rift chrome, HUD frame details, gem facets.
    static let alienViolet = UIColor(red: 0.62, green: 0.34, blue: 1.0, alpha: 1)
    static let alienVioletSoft = UIColor(red: 0.62, green: 0.34, blue: 1.0, alpha: 0.4)
    static let alienMagentaHot = UIColor(red: 0.92, green: 0.55, blue: 1.0, alpha: 1)
}


enum GameMaterials {
    static func laneCore(tint: UIColor = GamePalette.neonCyan) -> UnlitMaterial {
        UnlitMaterial(color: tint)
    }
    static func hitFlash() -> any RealityKit.Material {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: GamePalette.hazardRed)
        material.emissiveColor = .init(color: GamePalette.hazardRed)
        material.emissiveIntensity = 0.65
        material.blending = .transparent(opacity: .init(floatLiteral: 0.3))
        return material
    }
}

@MainActor
enum GameVisualBuilders {
    static func makeCoin(radius: Float, tint: UIColor = GamePalette.coinGold,
                         hot: UIColor = GamePalette.coinGoldHot, tintsFaceTexture: Bool = false,
                         seed: UInt64 = 0) -> Entity {
        let root = Entity()
        root.name = "coin"
        if let visual = BiomeAssetCatalog.clone(BiomeAssetID.varied("token", seed: seed)) {
            visual.scale = SIMD3(repeating: radius / 0.07)
            visual.orientation = simd_quatf(angle: SpawnVisualVariation.yaw(seed), axis: SIMD3(0, 1, 0))
            if tintsFaceTexture { BiomeAssetCatalog.tint(visual, role: "tint_pickup", color: tint) }
            BiomeAssetCatalog.tint(
                visual,
                role: "tint_hot",
                color: SpawnVisualVariation.accent(base: hot, alternate: tint, seed: seed)
            )
            root.addChild(visual)
        } else {
            root.addChild(ModelEntity(mesh: .generateSphere(radius: radius),
                                      materials: [UnlitMaterial(color: hot)]))
        }
        return root
    }

    /// Arrange authored one-meter modules; shorten only the final segment.
    static func makeTrack(width: Float, depth: Float, laneXs: [Float],
                          biome: EnvironmentID = .emberRun) -> Entity {
        let root = Entity()
        root.name = "trackAssembly"
        let count = max(1, Int(ceil(depth)))
        for index in 0..<count {
            let length = min(1, depth - Float(index))
            let z = -depth * 0.5 + Float(index) + length * 0.5
            if let tile = BiomeAssetCatalog.clone("track_segment") {
                tile.scale = SIMD3(width / 3.2, 1, length)
                tile.position.z = z
                root.addChild(tile)
            } else {
                let tile = ModelEntity(mesh: .generateBox(width: width, height: 0.025, depth: length),
                    materials: [SimpleMaterial(color: GamePalette.trackInk, roughness: 0.8, isMetallic: false)])
                tile.position = SIMD3(0, -0.013, z)
                root.addChild(tile)
            }
            if let insert = BiomeAssetCatalog.clone("floor_\(biome.rawValue)") {
                insert.scale = SIMD3(width / 3.2, 1, length)
                insert.position.z = z
                root.addChild(insert)
            }
            for sign: Float in [-1, 1] {
                if let rail = BiomeAssetCatalog.clone("rail_segment") {
                    rail.position = SIMD3(sign * width * 0.5, 0.05, z)
                    rail.scale.z = length
                    root.addChild(rail)
                }
            }
        }
        for sign: Float in [-1, 1] {
            if let endcap = BiomeAssetCatalog.clone("track_endcap") {
                endcap.position = SIMD3(0, 0, sign * max(0, depth * 0.5 - 0.06))
                endcap.scale.x = width / 3.2
                root.addChild(endcap)
            }
        }
        return root
    }

    static func makePortalRim(width: Float, height: Float, cornerRadius: Float, thickness: Float) -> Entity {
        let root = Entity()
        root.name = "portalRim"
        if let visual = BiomeAssetCatalog.clone("rift_frame") {
            visual.scale = SIMD3(width / 3.6, height / 2.5, 1)
            root.addChild(visual)
        }
        addPortalEnergy(to: root, name: "riftEnergyOuter", radii: SIMD2(width * 0.536, height * 0.542), z: 0.30)
        addPortalEnergy(to: root, name: "riftEnergyInner", radii: SIMD2(width * 0.515, height * 0.517), z: 0.23)
        return root
    }

    private static func addPortalEnergy(to root: Entity, name: String, radii: SIMD2<Float>, z: Float) {
        guard let ring = BiomeAssetCatalog.clone("rift_energy") else { return }
        let ellipse = Entity()
        ellipse.name = name
        ellipse.scale = SIMD3(radii.x, radii.y, 1)
        ellipse.position.z = z
        ellipse.addChild(ring)
        root.addChild(ellipse)
    }

    static func animatePortalEnergy(in root: Entity, name: String, time: Float, speed: Float) {
        guard let ellipse = root.children.first(where: { $0.name == name }),
              let ring = ellipse.children.first else { return }
        ring.orientation = simd_quatf(angle: time * speed, axis: SIMD3(0, 0, 1))
        ring.components.set(OpacityComponent(opacity: 0.78 + 0.12 * sin(time * 1.4)))
    }

    static func makePortalInterior(portalHeight: Float, biome: EnvironmentID = .emberRun,
                                   scenerySeed: UInt64 = 0) -> Entity {
        let root = Entity()
        root.name = "portalInterior"
        if let environment = BiomeAssetCatalog.clone("environment_\(biome.rawValue)") {
            environment.position.y = -(portalHeight - 2.5) * 0.5
            root.addChild(environment)
        }
        for id in BiomeAssetID.kineticAssets(biome) {
            guard let landmark = BiomeAssetCatalog.clone(id) else { continue }
            // Matches the existing floor offset in both main and choice portals.
            // Landmarks are distant scenery, with no collision or input components.
            landmark.position.y = -(portalHeight - 2.5) * 0.5
            landmark.name = id.hasPrefix("landmark_") ? "kineticLandmark_\(biome.rawValue)" : "kineticAssembly_\(id)"
            root.addChild(landmark)
        }
        for (index, placement) in SceneryVariation.placements(biome: biome, seed: scenerySeed).enumerated() {
            guard let prop = BiomeAssetCatalog.clone(BiomeAssetID.prop(biome, variant: placement.variant)) else { continue }
            prop.name = "sceneryVariation_\(index)"
            prop.scale = placement.scale
            let yaw = simd_quatf(angle: placement.yaw, axis: SIMD3(0, 1, 0))
            let lean = simd_quatf(angle: placement.lean, axis: SIMD3(0, 0, 1))
            prop.orientation = yaw * lean
            prop.position = placement.position
            root.addChild(prop)
            // Tilt around the foot, then ground the actual imported mesh bounds.
            // These are decorative clones only; no collision components are added.
            prop.position.y += -portalHeight * 0.5 - prop.visualBounds(relativeTo: root).min.y
        }
        // Sparse peripheral flecks share the imported collect-shard geometry.
        if let mesh = BiomeAssetCatalog.mesh("fx_shard") {
            let palette = EnvironmentCatalog.profile(for: biome).palette
            for index in 0..<12 {
                let side: Float = index.isMultiple(of: 2) ? -1 : 1
                let mote = ModelEntity(mesh: mesh, materials: [EnvironmentMaterials.unlit(palette.portalAccent)])
                mote.name = "riftMote"
                let size: Float = biome == .ghostGlass ? 0.008 : 0.016
                mote.scale = SIMD3(size, biome == .stormPass ? size * 5 : size, size)
                let base = SIMD3<Float>(side * (1.85 + Float(index % 3) * 0.22),
                                       0.2 + Float(index % 4) * 0.55, -2 - Float(index) * 1.5)
                mote.position = base
                mote.components.set(RiftMoteComponent(basePosition: base, phase: Float(index) * 2.399,
                                                      radius: 0.09, falling: biome == .stormPass))
                root.addChild(mote)
            }
        }
        return root
    }

    static func makeStartMarker() -> Entity {
        let root = Entity()
        root.name = "startMarker"
        if let visual = BiomeAssetCatalog.clone("start_pad") { root.addChild(visual) }
        root.position.y = 0.03
        return root
    }

    static func makeJunctionPortal(option: RiftPortalOption, seed: UInt64) -> Entity {
        let root = Entity()
        root.name = "junctionPortal"
        let palette = EnvironmentCatalog.profile(for: option.environment).palette
        let color = EnvironmentMaterials.uiColor(palette.portalRim)
        if let frame = BiomeAssetCatalog.clone("junction_frame") {
            BiomeAssetCatalog.tint(frame, role: "tint_rim", color: color)
            root.addChild(frame)
        }
        // Each choice is an actual window into its destination, sharing cached
        // geometry with the main world while retaining its own portal target.
        let destination = Entity()
        destination.name = "junctionDestinationWorld"
        destination.components.set(WorldComponent())
        destination.addChild(makePortalInterior(portalHeight: 1.86, biome: option.environment, scenerySeed: seed))
        let previewWall = makeBiomeObstacle(biome: option.environment, width: 0.7, height: 1.8, depth: 0.7,
                                            profile: EnvironmentCatalog.profile(for: option.environment), seed: seed)
        previewWall.position = SIMD3(-0.75, -0.03, -5)
        destination.addChild(previewWall)
        let aperture = ModelEntity(mesh: BiomeAssetCatalog.mesh("junction_aperture")
            ?? .generatePlane(width: 0.76, height: 1.86), materials: [PortalMaterial()])
        aperture.name = "junctionAperture"
        aperture.components.set(PortalComponent(target: destination,
            clippingMode: .plane(.positiveZ), crossingMode: .plane(.positiveZ)))
        root.addChild(destination)
        root.addChild(aperture)
        addPortalEnergy(to: root, name: "junctionEnergy", radii: SIMD2(0.422, 0.985), z: 0.22)
        BiomeAssetCatalog.tint(root, role: "tint_rim", color: color)
        BiomeAssetCatalog.tint(root, role: "tint_hot", color: EnvironmentMaterials.lerpColor(color, .white, 0.4))
        let riskColor: UIColor = option.risk == .stable ? .systemMint
            : (option.risk == .charged ? .systemOrange : .systemRed)
        let markers = BiomeAssetCatalog.clone("junction_difficulty") ?? Entity()
        markers.name = "junctionDifficultyMarkers"
        markers.position = SIMD3(0, 1.005, 0.287)
        for tier in 1...option.risk.difficultyMarkerCount {
            BiomeAssetCatalog.tint(markers, role: "tier\(tier)", color: riskColor)
        }
        root.addChild(markers)

        let focus = BiomeAssetCatalog.clone("junction_focus") ?? Entity()
        focus.name = "junctionFocus"
        focus.position.z = 0.261
        BiomeAssetCatalog.tint(focus, role: "beam", color: EnvironmentMaterials.lerpColor(color, .white, 0.5))
        focus.isEnabled = false
        root.addChild(focus)
        if let modifier = option.modifier {
            let badge = BiomeAssetCatalog.clone("junction_badge") ?? Entity()
            badge.name = "junctionModifierGlyph"
            badge.position = SIMD3(0, -0.58, 0.277)
            if let icon = BiomeAssetCatalog.clone(modifier.junctionAsset) {
                icon.position.z = 0.048
                badge.addChild(icon)
            }
            root.addChild(badge)
        }
        return root
    }

    // Effect planes are runtime infrastructure, not authored scenery.
    static func makeHitFlash(width: Float = 3.5, height: Float = 2.4) -> ModelEntity {
        let flash = ModelEntity(mesh: .generatePlane(width: width, height: height, cornerRadius: 0.2),
                                materials: [GameMaterials.hitFlash()])
        flash.name = "hitFlash"
        return flash
    }

    static func makeCollectSpark(color: UIColor, radius: Float, colorIndex: Int = 0) -> ModelEntity {
        let root = ModelEntity()
        let mesh = BiomeAssetCatalog.mesh("fx_shard") ?? .generateSphere(radius: 1)
        let shard = ModelEntity(mesh: mesh, materials: [UnlitMaterial(color: color)])
        shard.scale = SIMD3(repeating: radius)
        root.addChild(shard)
        root.name = "collectSpark.\(colorIndex)"
        root.isEnabled = false
        return root
    }
}

// MARK: - Lightweight VFX state

struct BurstSpark {
    let entity: Entity
    var velocity: SIMD3<Float>
    var age: Float
    let lifetime: Float
}

/// Kinematics for a single collect-burst spark (pure; shared by pool spawn + tests).
enum CollectBurstMotion {
    static let sparkCount = 10
    static let lifetime: Float = 0.35
    static let colors: [UIColor] = [
        GamePalette.coinGoldHot,
        GamePalette.coinGold,
        GamePalette.neonCyanHot
    ]

    static func velocity(index: Int) -> SIMD3<Float> {
        let angle = Float(index) / Float(sparkCount) * (.pi * 2) + Float.random(in: -0.2...0.2)
        let speed = Float.random(in: 0.9...1.6)
        return SIMD3<Float>(
            cos(angle) * speed,
            Float.random(in: 0.4...1.2),
            sin(angle) * speed * 0.35
        )
    }
}

@MainActor
final class VisualFXController {
    /// Enough for several overlapping collects without allocating meshes mid-run.
    private static let poolCapacityPerColor = CollectBurstMotion.sparkCount * 3

    private var sparks: [BurstSpark] = []
    /// Color-segregated idle sparks, permanently parented under `fxRoot`.
    private var sparkPools: [[ModelEntity]] = Array(
        repeating: [],
        count: CollectBurstMotion.colors.count
    )
    private var didWarmSparkPool = false
    private let fxRoot = Entity()
    private var hitFlash: Entity?
    private var mergeCrystal: Entity?
    private var mergeAge: Float = 0
    private var hitFlashAge: Float = 0
    private let hitFlashLifetime: Float = 0.28
    private weak var parent: Entity?

    func attach(to parent: Entity) {
        self.parent = parent
        fxRoot.name = "visualFX"
        if fxRoot.parent !== parent {
            parent.addChild(fxRoot)
        }
        warmSparkPoolIfNeeded()
    }

    /// Pre-build spark meshes/materials so the first coin collect stays hitch-free.
    func prepare() {
        warmSparkPoolIfNeeded()
    }

    func clear() {
        for spark in sparks {
            recycleSpark(spark.entity)
        }
        sparks.removeAll()
        hitFlash?.removeFromParent()
        hitFlash = nil
        hitFlashAge = 0
        mergeCrystal?.removeFromParent()
        mergeCrystal = nil
    }

    func spawnCoinBurst(at position: SIMD3<Float>) {
        warmSparkPoolIfNeeded()

        for i in 0..<CollectBurstMotion.sparkCount {
            let colorIndex = i % CollectBurstMotion.colors.count
            let sphere = acquireSpark(colorIndex: colorIndex)
            // Same local space as gameplay root (fxRoot sits at identity under root).
            sphere.position = position
            sphere.scale = SIMD3(repeating: 1)
            sphere.isEnabled = true

            sparks.append(
                BurstSpark(
                    entity: sphere,
                    velocity: CollectBurstMotion.velocity(index: i),
                    age: 0,
                    lifetime: CollectBurstMotion.lifetime
                )
            )
        }
    }

    func spawnCrystalMerge(at position: SIMD3<Float>) {
        spawnCoinBurst(at: position)
        mergeCrystal?.removeFromParent()
        if let crystal = BiomeAssetCatalog.clone("crystal_combined") {
            crystal.position = position
            fxRoot.addChild(crystal)
            mergeCrystal = crystal
            mergeAge = 0
        }
    }

    func spawnHitFlash(near position: SIMD3<Float>) {
        guard let parent else { return }
        hitFlash?.removeFromParent()
        let flash = GameVisualBuilders.makeHitFlash()
        flash.position = SIMD3(position.x, max(1.2, position.y), position.z - 0.35)
        parent.addChild(flash)
        hitFlash = flash
        hitFlashAge = 0
    }

    func tick(deltaTime: Float) {
        if let crystal = mergeCrystal {
            mergeAge += deltaTime
            let t = min(1, mergeAge / 0.55)
            crystal.scale = SIMD3(repeating: 0.75 + sin(t * .pi) * 0.4)
            crystal.orientation = simd_quatf(angle: t * .pi, axis: SIMD3(0, 1, 0))
            crystal.components.set(OpacityComponent(opacity: 1 - t))
            if t >= 1 {
                crystal.removeFromParent()
                mergeCrystal = nil
            }
        }
        // Sparks.
        var alive: [BurstSpark] = []
        alive.reserveCapacity(sparks.count)
        for var spark in sparks {
            spark.age += deltaTime
            if spark.age >= spark.lifetime {
                recycleSpark(spark.entity)
                continue
            }
            spark.velocity.y -= 2.8 * deltaTime
            spark.entity.position += spark.velocity * deltaTime
            let life = 1.0 - spark.age / spark.lifetime
            spark.entity.scale = SIMD3(repeating: max(0.05, life))
            alive.append(spark)
        }
        sparks = alive

        // Hit flash fade.
        if let flash = hitFlash {
            hitFlashAge += deltaTime
            let t = hitFlashAge / hitFlashLifetime
            if t >= 1 {
                flash.removeFromParent()
                hitFlash = nil
            } else {
                let fade = 1.0 - t
                flash.scale = SIMD3(1 + t * 0.15, 1 + t * 0.15, 1)
                flash.components.set(OpacityComponent(opacity: fade))
                flash.position.z += deltaTime * 0.2
            }
        }
    }

    private func warmSparkPoolIfNeeded() {
        guard !didWarmSparkPool else { return }
        didWarmSparkPool = true
        for colorIndex in CollectBurstMotion.colors.indices {
            sparkPools[colorIndex].reserveCapacity(Self.poolCapacityPerColor)
            let color = CollectBurstMotion.colors[colorIndex]
            for _ in 0..<Self.poolCapacityPerColor {
                let radius = Float.random(in: 0.012...0.028)
                let spark = GameVisualBuilders.makeCollectSpark(
                    color: color,
                    radius: radius,
                    colorIndex: colorIndex
                )
                fxRoot.addChild(spark)
                sparkPools[colorIndex].append(spark)
            }
        }
    }

    private func acquireSpark(colorIndex: Int) -> ModelEntity {
        if let pooled = sparkPools[colorIndex].popLast() {
            return pooled
        }
        // Fallback keeps full burst visuals if overlapping collects exhaust the pool.
        let color = CollectBurstMotion.colors[colorIndex]
        let spark = GameVisualBuilders.makeCollectSpark(
            color: color,
            radius: Float.random(in: 0.012...0.028),
            colorIndex: colorIndex
        )
        fxRoot.addChild(spark)
        return spark
    }

    private func recycleSpark(_ entity: Entity) {
        entity.isEnabled = false
        entity.scale = SIMD3(repeating: 1)
        // Stay parented under fxRoot — no scene-graph remove/add on the collect hot path.
        guard let model = entity as? ModelEntity else { return }
        let colorIndex = sparkColorIndex(for: model)
        sparkPools[colorIndex].append(model)
    }

    private func sparkColorIndex(for model: ModelEntity) -> Int {
        // Materials were assigned at warm/fallback time; recover index from name tag if present.
        if let raw = model.name.split(separator: ".").last, let idx = Int(raw),
           sparkPools.indices.contains(idx) {
            return idx
        }
        return 0
    }
}
