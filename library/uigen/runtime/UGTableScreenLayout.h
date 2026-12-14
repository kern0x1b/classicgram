#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "UGTableRow.h"
#import "UGTableScreen.h"

@class UIColor;
@class UIViewController;

typedef NS_ENUM(NSInteger, UGTableScreenSelection) {
	UGTableScreenSelectionNone,
	UGTableScreenSelectionCopy,
	UGTableScreenSelectionRun,
	UGTableScreenSelectionChoose
};

BOOL UGTableRowIsPlate(UGTableRowKind kind);
BOOL UGTableRowHasDisclosure(UGTableRowKind kind);
BOOL UGTableRowIsAlwaysRedrawn(UGTableRowKind kind);
CGFloat UGTableScreenRowHeight(UGTableRowKind kind, CGFloat plateHeight, CGFloat rowHeight);
CGFloat UGTableScreenDetailRowHeight(CGFloat rowHeight, NSInteger detailLines, CGFloat detailLineHeight);
CGFloat UGTableScreenHeaderHeight(NSString *header, CGFloat untitledHeight);
CGFloat UGTableScreenFooterHeight(NSString *footer, CGFloat measuredHeight, CGFloat untitledHeight);
NSIndexPath *UGTableScreenIndexPathForIdentifier(UGTableScreen *screen, NSString *identifier);
UGTableRow *UGTableScreenRowAtIndexPath(UGTableScreen *screen, NSIndexPath *indexPath);
UGTableScreenSelection UGTableScreenSelectionForRow(UGTableRow *row);
NSString *UGTableScreenCopyLine(NSString *title, NSString *value);
BOOL UGTableScreenRowChanges(UGTableScreen *from, UGTableScreen *to, NSArray **removed, NSArray **inserted, NSArray **changed);
NSIndexSet *UGTableScreenFooterChanges(UGTableScreen *from, UGTableScreen *to);
BOOL UGTableScreenFootersInPlace(UGTableScreen *from, UGTableScreen *to, UGTableStyle style);
BOOL UGTableScreenRichFootersChanged(UGTableScreen *from, UGTableScreen *to);
NSArray *UGTableScreenChangedIndexPaths(UGTableScreen *from, UGTableScreen *to);
NSTimeInterval UGTableScreenCopiedIndicatorInterval(void);
BOOL UGTableScreenUsesGroupedSeparator(UGTableScreen *screen);
UIColor *UGTableScreenBackgroundColour(UGTableScreen *screen, UIColor *fallback);
BOOL UGTableScreenIsEmbedded(UIViewController *controller);
CGFloat UGTableScreenGroupedInset(CGFloat cellOriginX, CGFloat contentWidth, CGFloat tableWidth);
BOOL UGTableScreenMeasuresGroupedInset(UGTableStyle style, CGFloat width, CGFloat measuredWidth);
BOOL UGTableScreenInsetChanged(CGFloat measured, CGFloat stored);
UIViewContentMode UGTableRowImageContentModeFor(id<UGTableRowImageSource> source);
BOOL UGTableScreenAlignsTextLeading(UGTableScreen *screen, UGTableRowKind kind);
BOOL UGTableScreenHighlightsLinkWhite(UGTableScreen *screen, UGTableRowKind kind);
BOOL UGTableScreenReloadsOnAppear(UGTableScreen *screen);
