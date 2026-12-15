import Foundation
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import ClassicgramStyle

struct ClassicArtTests {
    @Test func everyArtIsInTheCatalogue() {
        #if canImport(UIKit)
        for art in ClassicArt.all {
            #expect(UIImage(named: art.name, in: Bundle.module, compatibleWith: nil) != nil, "\(art.name)")
        }
        #else
        #expect(Bundle.module.url(forResource: "Assets", withExtension: "car") != nil)
        #endif
    }

    @Test func progressFramesCoverTheSpinnerCycle() {
        #expect(ClassicArt.progress(1).name == "RProgress1")
        #expect(ClassicArt.progress(ClassicArt.progressFrameCount).name == "RProgress24")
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
    @Test func spinnerFramesStayInsideTheCycle() {
        for offset in stride(from: 0.0, to: 10.0, by: 0.037) {
            let frame = ClassicSpinnerStyle.frame(at: Date(timeIntervalSinceReferenceDate: offset))
            #expect((1...ClassicArt.progressFrameCount).contains(frame))
        }
    }
}
