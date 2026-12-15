import CoreGraphics
import Foundation
import Testing
@testable import ClassicgramStyle

struct ClassicArtTests {
    @Test func everyArtDecodesInAdvance() {
        for art in ClassicArt.all {
            #expect(ClassicArtCache.shared.image(for: art) != nil, "\(art.name)")
        }
    }

    @Test func thumbnailIsCappedByPixelSize() throws {
        let image = try #require(ClassicArtCache.shared.image(for: .headerButton, maxPixelSize: 8))
        #expect(max(image.width, image.height) <= 8)
    }
}

struct ClassicRowPositionTests {
    @Test func singleRowIsAlwaysSingle() {
        #expect(ClassicRowPosition.at(0, of: 1) == .single)
    }

    @Test func positionsFollowTheIndex() {
        #expect(ClassicRowPosition.at(0, of: 3) == .top)
        #expect(ClassicRowPosition.at(1, of: 3) == .middle)
        #expect(ClassicRowPosition.at(2, of: 3) == .bottom)
    }
}

struct ClassicAvatarTests {
    @Test func cornerRadiusMatchesTheObjCTable() {
        #expect(ClassicAvatar.cornerRadius(forSide: 70) == 9)
        #expect(ClassicAvatar.cornerRadius(forSide: 56) == 5)
        #expect(ClassicAvatar.cornerRadius(forSide: 40) == 4)
        #expect(ClassicAvatar.cornerRadius(forSide: 30) == 3)
        #expect(ClassicAvatar.cornerRadius(forSide: 20) == 2)
    }
}

struct ClassicSpinnerTests {
    @Test func spinnerStepStaysInsideTheRayCycle() {
        for offset in stride(from: 0.0, to: 10.0, by: 0.037) {
            let step = ClassicSpinnerStyle.step(at: Date(timeIntervalSinceReferenceDate: offset))
            #expect((0..<ClassicSpinnerStyle.rayCount).contains(step))
        }
    }
}
