import SpriteKit
import UIKit

enum SK {
    static func color(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
        UIColor(hex: hex, alpha: alpha)
    }

    static func rect(size: CGSize, radius: CGFloat = 0, color: UIColor, alpha: CGFloat = 1) -> SKShapeNode {
        let node: SKShapeNode
        if radius > 0 {
            node = SKShapeNode(rectOf: size, cornerRadius: radius)
        } else {
            node = SKShapeNode(rectOf: size)
        }
        node.fillColor = color
        node.strokeColor = .clear
        node.alpha = alpha
        node.isAntialiased = true
        return node
    }

    static func circle(radius: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SKShapeNode {
        let node = SKShapeNode(circleOfRadius: radius)
        node.fillColor = color
        node.strokeColor = .clear
        node.alpha = alpha
        return node
    }

    static func ellipse(size: CGSize, color: UIColor, alpha: CGFloat = 1) -> SKShapeNode {
        let node = SKShapeNode(ellipseOf: size)
        node.fillColor = color
        node.strokeColor = .clear
        node.alpha = alpha
        return node
    }

    static func poly(_ points: [CGPoint], color: UIColor, alpha: CGFloat = 1) -> SKShapeNode {
        let path = CGMutablePath()
        if let first = points.first {
            path.move(to: first)
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
            path.closeSubpath()
        }
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = color
        node.lineWidth = 1
        node.lineJoin = .round
        node.alpha = alpha
        return node
    }

    static func line(_ points: [CGPoint], color: UIColor, width: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        if let first = points.first {
            path.move(to: first)
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }
        let node = SKShapeNode(path: path)
        node.fillColor = .clear
        node.strokeColor = color
        node.lineWidth = width
        node.lineCap = .round
        node.lineJoin = .round
        return node
    }

    static func label(_ text: String, size: CGFloat, color: UIColor, weight: String = "Semibold") -> SKLabelNode {
        let node = SKLabelNode(fontNamed: "PingFangSC-\(weight)")
        node.text = text
        node.fontSize = size
        node.fontColor = color
        node.verticalAlignmentMode = .center
        node.horizontalAlignmentMode = .center
        return node
    }
}

enum BlockArt {
    // MARK: - Trash

    static func trashGlyph(kind: TrashKind) -> SKNode {
        let node = SKNode()
        switch kind {
        case .bottle:
            let body = SK.rect(size: CGSize(width: 12, height: 17), radius: 4, color: SK.color(0x86BFF6))
            body.position = CGPoint(x: 0, y: -5)
            node.addChild(body)
            let label = SK.rect(size: CGSize(width: 12, height: 6), radius: 0, color: SK.color(0xFFF6E3))
            label.position = CGPoint(x: 0, y: -5)
            node.addChild(label)
            let neck = SK.rect(size: CGSize(width: 5, height: 5), radius: 1, color: SK.color(0x86BFF6))
            neck.position = CGPoint(x: 0, y: 5.5)
            node.addChild(neck)
            let cap = SK.rect(size: CGSize(width: 9, height: 4), radius: 2, color: SK.color(0x005FB6))
            cap.position = CGPoint(x: 0, y: 9.5)
            node.addChild(cap)
        case .bag:
            let body = SK.rect(size: CGSize(width: 20, height: 18), radius: 6, color: SK.color(0xE2D5D4))
            body.position = CGPoint(x: 0, y: -3)
            node.addChild(body)
            let fold = SK.rect(size: CGSize(width: 20, height: 5), radius: 2.5, color: SK.color(0xB9C4CE))
            fold.position = CGPoint(x: 0, y: -10)
            node.addChild(fold)
            let knot = SK.rect(size: CGSize(width: 8, height: 6), radius: 3, color: SK.color(0xB9C4CE))
            knot.position = CGPoint(x: 0, y: 8)
            node.addChild(knot)
        case .straw:
            let straw = SK.rect(size: CGSize(width: 4.5, height: 26), radius: 2, color: SK.color(0xDF7169))
            straw.zRotation = 0.4
            node.addChild(straw)
            let stripe = SK.rect(size: CGSize(width: 4.5, height: 4), radius: 0, color: SK.color(0xFFF6E3))
            stripe.position = CGPoint(x: 2, y: 1)
            stripe.zRotation = 0.4
            node.addChild(stripe)
        case .cap:
            let outer = SK.circle(radius: 9, color: SK.color(0x005FB6))
            node.addChild(outer)
            let inner = SK.circle(radius: 5, color: SK.color(0x86BFF6))
            node.addChild(inner)
            let hole = SK.circle(radius: 2, color: SK.color(0xFFF6E3))
            node.addChild(hole)
        case .can:
            let body = SK.rect(size: CGSize(width: 14, height: 22), radius: 3, color: SK.color(0xD94730))
            node.addChild(body)
            let top = SK.rect(size: CGSize(width: 14, height: 3.5), radius: 1.5, color: SK.color(0xE2D5D4))
            top.position = CGPoint(x: 0, y: 10)
            node.addChild(top)
            let bottom = SK.rect(size: CGSize(width: 14, height: 3.5), radius: 1.5, color: SK.color(0xE2D5D4))
            bottom.position = CGPoint(x: 0, y: -10)
            node.addChild(bottom)
            let band = SK.rect(size: CGSize(width: 14, height: 4), radius: 0, color: SK.color(0xFFF6E3))
            node.addChild(band)
        case .lid:
            let outer = SK.circle(radius: 10, color: SK.color(0xD39608))
            node.addChild(outer)
            let inner = SK.circle(radius: 6.5, color: SK.color(0x9D6E01))
            node.addChild(inner)
            let tab = SK.rect(size: CGSize(width: 6, height: 3), radius: 1.5, color: SK.color(0xF3E4C6))
            tab.position = CGPoint(x: 3, y: 3)
            tab.zRotation = -0.5
            node.addChild(tab)
        case .net:
            let frame = SKShapeNode(rectOf: CGSize(width: 19, height: 19), cornerRadius: 2)
            frame.fillColor = .clear
            frame.strokeColor = SK.color(0xB05F36)
            frame.lineWidth = 3
            frame.zRotation = 0.78
            node.addChild(frame)
            node.addChild(SK.line([CGPoint(x: -9, y: 0), CGPoint(x: 9, y: 0)], color: SK.color(0xB05F36), width: 2.4))
            node.addChild(SK.line([CGPoint(x: 0, y: -9), CGPoint(x: 0, y: 9)], color: SK.color(0xB05F36), width: 2.4))
        case .rope:
            let ring = SKShapeNode(circleOfRadius: 9)
            ring.fillColor = .clear
            ring.strokeColor = SK.color(0xB05F36)
            ring.lineWidth = 4
            node.addChild(ring)
            let knot = SK.circle(radius: 3.5, color: SK.color(0x8A4726))
            knot.position = CGPoint(x: 7, y: 7)
            node.addChild(knot)
        }
        return node
    }

    // MARK: - Bins

    static func binGlyph(kind: BinKind) -> SKNode {
        let node = SKNode()
        let white = SK.color(0xFFF6E3)
        switch kind {
        case .plastic:
            let body = SK.rect(size: CGSize(width: 15, height: 20), radius: 5, color: white)
            body.position = CGPoint(x: 0, y: -4)
            node.addChild(body)
            let label = SK.rect(size: CGSize(width: 9, height: 5), radius: 2, color: SK.color(0x005FB6))
            label.position = CGPoint(x: 0, y: -4)
            node.addChild(label)
            let neck = SK.rect(size: CGSize(width: 6, height: 6), radius: 1, color: white)
            neck.position = CGPoint(x: 0, y: 8)
            node.addChild(neck)
            let cap = SK.rect(size: CGSize(width: 10, height: 4.5), radius: 2, color: white)
            cap.position = CGPoint(x: 0, y: 12.5)
            node.addChild(cap)
        case .metal:
            let body = SK.rect(size: CGSize(width: 19, height: 22), radius: 5, color: white)
            body.position = CGPoint(x: 0, y: -2)
            node.addChild(body)
            let lid = SK.ellipse(size: CGSize(width: 19, height: 7), color: white)
            lid.position = CGPoint(x: 0, y: 9)
            node.addChild(lid)
            let lidLine = SK.rect(size: CGSize(width: 19, height: 2), radius: 0, color: SK.color(0xD39608))
            lidLine.position = CGPoint(x: 0, y: 7)
            node.addChild(lidLine)
            let tab = SKShapeNode(circleOfRadius: 3)
            tab.fillColor = .clear
            tab.strokeColor = SK.color(0xD39608)
            tab.lineWidth = 1.8
            tab.position = CGPoint(x: 0, y: 9.5)
            node.addChild(tab)
            let band = SK.rect(size: CGSize(width: 19, height: 2.5), radius: 0, color: SK.color(0xD39608))
            band.position = CGPoint(x: 0, y: -5)
            node.addChild(band)
        case .net:
            let frame = SKShapeNode(rectOf: CGSize(width: 22, height: 22), cornerRadius: 2)
            frame.fillColor = .clear
            frame.strokeColor = white
            frame.lineWidth = 3.2
            frame.zRotation = 0.78
            node.addChild(frame)
            node.addChild(SK.line([CGPoint(x: -10, y: 0), CGPoint(x: 10, y: 0)], color: white, width: 2.4))
            node.addChild(SK.line([CGPoint(x: 0, y: -10), CGPoint(x: 0, y: 10)], color: white, width: 2.4))
        }
        return node
    }

    // MARK: - Creatures

    static func creatureGlyph(kind: CreatureKind) -> SKNode {
        let node = SKNode()
        switch kind {
        case .starfish:
            var points: [CGPoint] = []
            for i in 0..<10 {
                let angle = CGFloat(i) * .pi / 5 + .pi / 2
                let radius: CGFloat = i % 2 == 0 ? 15 : 6.5
                points.append(CGPoint(x: cos(angle) * radius, y: sin(angle) * radius - 1))
            }
            node.addChild(SK.poly(points, color: SK.color(0xF19122)))
            let center = SK.circle(radius: 4, color: SK.color(0xF3AF19))
            center.position = CGPoint(x: 0, y: -1)
            node.addChild(center)
        case .shell:
            let fan = SK.circle(radius: 12, color: SK.color(0xDF7169))
            fan.position = CGPoint(x: 0, y: -1)
            node.addChild(fan)
            let base = SK.rect(size: CGSize(width: 16, height: 6), radius: 3, color: SK.color(0xB9651E))
            base.position = CGPoint(x: 0, y: -11)
            node.addChild(base)
            for dx in [-6.0, 0.0, 6.0] {
                let rib = SK.line(
                    [CGPoint(x: CGFloat(dx) * 0.2, y: -8), CGPoint(x: CGFloat(dx), y: 6)],
                    color: SK.color(0xFFF6E3, alpha: 0.7),
                    width: 1.6
                )
                node.addChild(rib)
            }
        case .crab:
            let body = SK.ellipse(size: CGSize(width: 22, height: 16), color: SK.color(0xD94730))
            body.position = CGPoint(x: 0, y: -2)
            node.addChild(body)
            let clawL = SK.circle(radius: 5, color: SK.color(0xD94730))
            clawL.position = CGPoint(x: -12, y: 7)
            node.addChild(clawL)
            let clawR = SK.circle(radius: 5, color: SK.color(0xD94730))
            clawR.position = CGPoint(x: 12, y: 7)
            node.addChild(clawR)
            for dx in [-5.0, 5.0] {
                let eye = SK.circle(radius: 2.6, color: SK.color(0xFFF6E3))
                eye.position = CGPoint(x: CGFloat(dx), y: 4)
                node.addChild(eye)
                let pupil = SK.circle(radius: 1.2, color: SK.color(0x2B2118))
                pupil.position = CGPoint(x: CGFloat(dx), y: 4.5)
                node.addChild(pupil)
            }
            let smile = SK.line(
                [CGPoint(x: -3, y: -2), CGPoint(x: 0, y: -4), CGPoint(x: 3, y: -2)],
                color: SK.color(0x2B2118),
                width: 1.4
            )
            node.addChild(smile)
        case .leafySeadragon:
            let stem = SK.ellipse(size: CGSize(width: 8, height: 22), color: SK.color(0x86962F))
            stem.position = CGPoint(x: 0, y: -2)
            stem.zRotation = 0.25
            node.addChild(stem)
            let leafL = SK.ellipse(size: CGSize(width: 14, height: 7), color: SK.color(0xCED461))
            leafL.position = CGPoint(x: -8, y: 2)
            leafL.zRotation = 0.5
            node.addChild(leafL)
            let leafR = SK.ellipse(size: CGSize(width: 13, height: 6), color: SK.color(0x86962F))
            leafR.position = CGPoint(x: 7, y: 9)
            leafR.zRotation = -0.6
            node.addChild(leafR)
            let snout = SK.rect(size: CGSize(width: 10, height: 4), radius: 2, color: SK.color(0x86962F))
            snout.position = CGPoint(x: 8, y: 12)
            snout.zRotation = -0.2
            node.addChild(snout)
            let eye = SK.circle(radius: 2, color: SK.color(0x2B2118))
            eye.position = CGPoint(x: 1, y: 13)
            node.addChild(eye)
        default:
            let blob = SK.circle(radius: 10, color: SK.color(0xF19122))
            node.addChild(blob)
            let eyeL = SK.circle(radius: 1.8, color: SK.color(0x2B2118))
            eyeL.position = CGPoint(x: -4, y: 3)
            node.addChild(eyeL)
            let eyeR = SK.circle(radius: 1.8, color: SK.color(0x2B2118))
            eyeR.position = CGPoint(x: 4, y: 3)
            node.addChild(eyeR)
        }
        return node
    }

    // MARK: - Otter (faceted one-piece oval, light from top-left, native height ~150)

    static func otter(height: CGFloat = 150) -> SKNode {
        let root = SKNode()
        root.name = "otter"

        let shadow = SK.ellipse(size: CGSize(width: 92, height: 16), color: SK.color(0x2B2118, alpha: 0.2))
        shadow.position = CGPoint(x: 0, y: -76)
        root.addChild(shadow)

        // tail behind body
        let tail = SK.ellipse(size: CGSize(width: 58, height: 22), color: SK.color(0x81582D))
        tail.position = CGPoint(x: 40, y: -60)
        tail.zRotation = -0.35
        root.addChild(tail)
        let tailTip = SK.ellipse(size: CGSize(width: 24, height: 18), color: SK.color(0x5A3C1C))
        tailTip.position = CGPoint(x: 60, y: -70)
        tailTip.zRotation = -0.35
        root.addChild(tailTip)

        // ears behind head
        let leftEar = SK.circle(radius: 10, color: SK.color(0xB88046))
        leftEar.position = CGPoint(x: -33, y: 50)
        root.addChild(leftEar)
        let leftEarIn = SK.circle(radius: 5.5, color: SK.color(0x81582D))
        leftEarIn.position = CGPoint(x: -32, y: 51)
        root.addChild(leftEarIn)
        let rightEar = SK.circle(radius: 10, color: SK.color(0x81582D))
        rightEar.position = CGPoint(x: 33, y: 50)
        root.addChild(rightEar)
        let rightEarIn = SK.circle(radius: 5.5, color: SK.color(0x5A3C1C))
        rightEarIn.position = CGPoint(x: 32, y: 51)
        root.addChild(rightEarIn)

        // dark rim + one-piece body
        let rim = SK.ellipse(size: CGSize(width: 104, height: 132), color: SK.color(0x5A3C1C))
        rim.position = CGPoint(x: 1, y: -7)
        root.addChild(rim)
        let body = SK.ellipse(size: CGSize(width: 100, height: 128), color: SK.color(0xB88046))
        body.position = CGPoint(x: 0, y: -6)
        root.addChild(body)

        // lit facets (top-left light)
        root.addChild(SK.poly([CGPoint(x: -26, y: 49), CGPoint(x: 0, y: 57), CGPoint(x: 22, y: 50), CGPoint(x: 6, y: 38), CGPoint(x: -8, y: 34)], color: SK.color(0xE3A564)))
        root.addChild(SK.poly([CGPoint(x: -46, y: 20), CGPoint(x: -26, y: 49), CGPoint(x: -8, y: 34), CGPoint(x: -24, y: 4), CGPoint(x: -42, y: 2)], color: SK.color(0xE3A564)))
        root.addChild(SK.poly([CGPoint(x: -24, y: 4), CGPoint(x: -8, y: 34), CGPoint(x: 10, y: 34), CGPoint(x: 4, y: 14), CGPoint(x: -12, y: 0)], color: SK.color(0xE3A564)))
        // shade facets (right / lower)
        root.addChild(SK.poly([CGPoint(x: 22, y: 50), CGPoint(x: 44, y: 20), CGPoint(x: 40, y: -22), CGPoint(x: 28, y: -12), CGPoint(x: 30, y: 14), CGPoint(x: 10, y: 34)], color: SK.color(0x81582D)))
        root.addChild(SK.poly([CGPoint(x: 40, y: -22), CGPoint(x: 34, y: -44), CGPoint(x: 12, y: -64), CGPoint(x: 20, y: -36), CGPoint(x: 28, y: -12)], color: SK.color(0x81582D)))
        root.addChild(SK.poly([CGPoint(x: 34, y: -44), CGPoint(x: 24, y: -60), CGPoint(x: 12, y: -66), CGPoint(x: 18, y: -50)], color: SK.color(0x5A3C1C)))
        root.addChild(SK.poly([CGPoint(x: -44, y: -4), CGPoint(x: -36, y: -34), CGPoint(x: -26, y: -14), CGPoint(x: -34, y: 2)], color: SK.color(0x81582D)))

        // arms
        let leftArm = SK.ellipse(size: CGSize(width: 17, height: 36), color: SK.color(0xE3A564))
        leftArm.position = CGPoint(x: -43, y: -14)
        leftArm.zRotation = -0.3
        root.addChild(leftArm)
        let rightArm = SK.ellipse(size: CGSize(width: 17, height: 36), color: SK.color(0x81582D))
        rightArm.position = CGPoint(x: 43, y: -14)
        rightArm.zRotation = 0.3
        root.addChild(rightArm)

        // cream belly with facets
        let belly = SK.ellipse(size: CGSize(width: 54, height: 62), color: SK.color(0xD5AA7E))
        belly.position = CGPoint(x: 0, y: -34)
        root.addChild(belly)
        root.addChild(SK.poly([CGPoint(x: -25, y: -22), CGPoint(x: -15, y: -4), CGPoint(x: -1, y: 0), CGPoint(x: -7, y: -18), CGPoint(x: -19, y: -30)], color: SK.color(0xE2B683)))
        root.addChild(SK.poly([CGPoint(x: 17, y: -10), CGPoint(x: 26, y: -28), CGPoint(x: 17, y: -52), CGPoint(x: 9, y: -28)], color: SK.color(0xC59B76)))
        root.addChild(SK.poly([CGPoint(x: 17, y: -52), CGPoint(x: 3, y: -64), CGPoint(x: -5, y: -63), CGPoint(x: 7, y: -48)], color: SK.color(0xC59B76)))

        // feet
        let leftFoot = SK.ellipse(size: CGSize(width: 28, height: 14), color: SK.color(0x81582D))
        leftFoot.position = CGPoint(x: -20, y: -66)
        root.addChild(leftFoot)
        let rightFoot = SK.ellipse(size: CGSize(width: 28, height: 14), color: SK.color(0x5A3C1C))
        rightFoot.position = CGPoint(x: 20, y: -66)
        root.addChild(rightFoot)

        // eyes
        let eyeL = SK.circle(radius: 5, color: SK.color(0x2B2118))
        eyeL.position = CGPoint(x: -21, y: 28)
        root.addChild(eyeL)
        let eyeR = SK.circle(radius: 5, color: SK.color(0x2B2118))
        eyeR.position = CGPoint(x: 21, y: 28)
        root.addChild(eyeR)
        let glintL = SK.circle(radius: 1.8, color: SK.color(0xFFF6E3))
        glintL.position = CGPoint(x: -22.5, y: 30)
        root.addChild(glintL)
        let glintR = SK.circle(radius: 1.8, color: SK.color(0xFFF6E3))
        glintR.position = CGPoint(x: 19.5, y: 30)
        root.addChild(glintR)

        // determined brows (inner low, outer high)
        let browL = SK.rect(size: CGSize(width: 15, height: 4.5), radius: 2.25, color: SK.color(0x3A2A1C))
        browL.position = CGPoint(x: -22, y: 38.5)
        browL.zRotation = -0.35
        root.addChild(browL)
        let browR = SK.rect(size: CGSize(width: 15, height: 4.5), radius: 2.25, color: SK.color(0x3A2A1C))
        browR.position = CGPoint(x: 22, y: 38.5)
        browR.zRotation = 0.35
        root.addChild(browR)

        // protruding muzzle
        let muzzle = SK.rect(size: CGSize(width: 38, height: 26), radius: 13, color: SK.color(0xCC9A64))
        muzzle.position = CGPoint(x: 0, y: 12)
        root.addChild(muzzle)
        root.addChild(SK.poly([CGPoint(x: -18, y: 12), CGPoint(x: -11, y: 24), CGPoint(x: 2, y: 24), CGPoint(x: -4, y: 14)], color: SK.color(0xD9AC76)))
        root.addChild(SK.poly([CGPoint(x: 18, y: 8), CGPoint(x: 12, y: -1), CGPoint(x: 2, y: -1), CGPoint(x: 10, y: 9)], color: SK.color(0xB98A55)))

        // rounded inverted-triangle nose + highlight
        root.addChild(SK.poly([CGPoint(x: -6.5, y: 21), CGPoint(x: 6.5, y: 21), CGPoint(x: 0, y: 12.5)], color: SK.color(0x2B2118)))
        let noseGlint = SK.circle(radius: 1.5, color: SK.color(0xFFF6E3))
        noseGlint.position = CGPoint(x: -2.2, y: 19)
        root.addChild(noseGlint)

        // symmetric "omega" smile below nose
        let mouthPath = CGMutablePath()
        mouthPath.move(to: CGPoint(x: -6.5, y: 10.5))
        mouthPath.addQuadCurve(to: CGPoint(x: 0, y: 10.5), control: CGPoint(x: -3.25, y: 3))
        mouthPath.move(to: CGPoint(x: 0, y: 10.5))
        mouthPath.addQuadCurve(to: CGPoint(x: 6.5, y: 10.5), control: CGPoint(x: 3.25, y: 3))
        let mouth = SKShapeNode(path: mouthPath)
        mouth.fillColor = .clear
        mouth.strokeColor = SK.color(0x2B2118)
        mouth.lineWidth = 2.2
        mouth.lineCap = .round
        mouth.lineJoin = .round
        root.addChild(mouth)

        // whiskers rooted at muzzle sides
        let whisker = SK.color(0x3A2A1C)
        root.addChild(SK.line([CGPoint(x: -19, y: 15), CGPoint(x: -36, y: 19)], color: whisker, width: 1.6))
        root.addChild(SK.line([CGPoint(x: -19, y: 10), CGPoint(x: -36, y: 8)], color: whisker, width: 1.6))
        root.addChild(SK.line([CGPoint(x: 19, y: 15), CGPoint(x: 36, y: 19)], color: whisker, width: 1.6))
        root.addChild(SK.line([CGPoint(x: 19, y: 10), CGPoint(x: 36, y: 8)], color: whisker, width: 1.6))

        // sprout
        root.addChild(SK.line([CGPoint(x: 2, y: 56), CGPoint(x: 5, y: 72)], color: SK.color(0x7A8B2C), width: 4))
        let leafLeft = SK.ellipse(size: CGSize(width: 17, height: 9), color: SK.color(0x86962F))
        leafLeft.position = CGPoint(x: -4, y: 73)
        leafLeft.zRotation = 0.5
        root.addChild(leafLeft)
        let leafRight = SK.ellipse(size: CGSize(width: 20, height: 10), color: SK.color(0x86962F))
        leafRight.position = CGPoint(x: 13, y: 77)
        leafRight.zRotation = -0.5
        root.addChild(leafRight)
        let leafGlint = SK.ellipse(size: CGSize(width: 9, height: 4), color: SK.color(0xCED461))
        leafGlint.position = CGPoint(x: 14, y: 78.5)
        leafGlint.zRotation = -0.5
        root.addChild(leafGlint)

        root.setScale(height / 150.0)
        return root
    }
}
