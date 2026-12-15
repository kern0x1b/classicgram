import ImageIO
import SwiftUI

public struct ClassicArt: Hashable, Sendable {
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    public static let navBarBackground = ClassicArt("NavBarBackground")
    public static let settingsBackground = ClassicArt("SettingsBackground")
    public static let backButton = ClassicArt("BackButton")
    public static let backButtonPressed = ClassicArt("BackButton_Pressed")
    public static let headerButton = ClassicArt("HeaderButton")
    public static let headerButtonPressed = ClassicArt("HeaderButton_Pressed")
    public static let headerButtonBlue = ClassicArt("HeaderButton_Blue")
    public static let headerButtonBluePressed = ClassicArt("HeaderButton_Blue_Pressed")
    public static let groupedCellTop = ClassicArt("GroupedCellTop")
    public static let groupedCellBottom = ClassicArt("GroupedCellBottom")
    public static let cell88 = ClassicArt("Cell88")
    public static let cellHighlighted88 = ClassicArt("CellHighlighted88")
    public static let groupedActionButton = ClassicArt("GroupedActionButton")
    public static let groupedActionButtonHighlighted = ClassicArt("GroupedActionButton_Highlighted")
    public static let buttonGroupLeft = ClassicArt("ButtonGroupLeft")
    public static let buttonGroupLeftHighlighted = ClassicArt("ButtonGroupLeft_Highlighted")
    public static let buttonGroupCenter = ClassicArt("ButtonGroupCenter")
    public static let buttonGroupCenterHighlighted = ClassicArt("ButtonGroupCenter_Highlighted")
    public static let buttonGroupRight = ClassicArt("ButtonGroupRight")
    public static let buttonGroupRightHighlighted = ClassicArt("ButtonGroupRight_Highlighted")
    public static let dialogListCell = ClassicArt("DialogListCell")
    public static let dialogListCellHighlighted = ClassicArt("DialogListCellHighlighted")
    public static let unreadBadge = ClassicArt("DialogListUnreadBadge")
    public static let unreadBadgeHighlighted = ClassicArt("DialogListUnreadBadge_Highlighted")
    public static let dialogListArrow = ClassicArt("DialogListArrow")
    public static let dialogListArrowHighlighted = ClassicArt("DialogListArrow_Highlighted")
    public static let dialogListRead = ClassicArt("DialogListRead")
    public static let dialogListSent = ClassicArt("DialogListSent")
    public static let dialogListPending = ClassicArt("DialogListPending")
    public static let dialogListMuted = ClassicArt("DialogList_Muted")
    public static let dialogListGroupChatIcon = ClassicArt("DialogListGroupChatIcon")
    public static let dialogErrorBadge = ClassicArt("DialogErrorBadge")
    public static let premiumStar = ClassicArt("PremiumStar")
    public static let menuDisclosure = ClassicArt("MenuDisclosureIndicator")
    public static let menuDisclosureHighlighted = ClassicArt("MenuDisclosureIndicator_Highlighted")
    public static let listCheck = ClassicArt("ListCheck")
    public static let searchBarBackground = ClassicArt("SearchBarBackground")
    public static let searchInputField = ClassicArt("SearchInputField")
    public static let searchBarIcon = ClassicArt("SearchBarIcon")

    public static func progress(_ frame: Int) -> ClassicArt {
        ClassicArt("RProgress\(frame)")
    }

    public static let progressFrameCount = 24

    public static var all: [ClassicArt] {
        let fixed: [ClassicArt] = [
            navBarBackground, settingsBackground, backButton, backButtonPressed,
            headerButton, headerButtonPressed, headerButtonBlue, headerButtonBluePressed,
            groupedCellTop, groupedCellBottom, cell88, cellHighlighted88,
            groupedActionButton, groupedActionButtonHighlighted,
            buttonGroupLeft, buttonGroupLeftHighlighted, buttonGroupCenter, buttonGroupCenterHighlighted,
            buttonGroupRight, buttonGroupRightHighlighted,
            dialogListCell, dialogListCellHighlighted, unreadBadge, unreadBadgeHighlighted,
            dialogListArrow, dialogListArrowHighlighted, dialogListRead, dialogListSent,
            dialogListPending, dialogListMuted, dialogListGroupChatIcon, dialogErrorBadge, premiumStar,
            menuDisclosure, menuDisclosureHighlighted, listCheck,
            searchBarBackground, searchInputField, searchBarIcon,
        ]
        return fixed + (1...progressFrameCount).map { progress($0) }
    }
}

@MainActor
public enum ClassicArtCache {
    private static var decoded: [String: CGImage] = [:]

    public static func prewarm() {
        for art in ClassicArt.all {
            _ = cgImage(for: art)
        }
    }

    static func cgImage(for art: ClassicArt) -> CGImage? {
        if let image = decoded[art.name] {
            return image
        }
        guard let url = Bundle.module.url(forResource: art.name + "@2x", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(
                  source,
                  0,
                  [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
              )
        else {
            return nil
        }
        decoded[art.name] = image
        return image
    }
}

public extension Image {
    @MainActor
    init(_ art: ClassicArt) {
        if let image = ClassicArtCache.cgImage(for: art) {
            self.init(decorative: image, scale: 2)
        } else {
            self.init(art.name, bundle: .module)
        }
    }
}
