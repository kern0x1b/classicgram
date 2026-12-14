#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "UGTableEnvironment.h"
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
UGTableFooterTone UGTableScreenFooterTone(BOOL positive, BOOL negative);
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
BOOL UGTableScreenWidthChanged(CGFloat width, CGFloat laidOut);
BOOL UGTableScreenEditingEnded(BOOL wasEditing, BOOL editing);
BOOL UGTableScreenEditingChanged(BOOL wasEditing, BOOL editing);
BOOL UGTableScreenHidesTrailingSeparators(UGTableStyle style, CGFloat footerHeight);
NSArray *UGTableScreenRowsWithImages(NSArray *rows);
BOOL UGTableScreenShouldCancelImage(id<UGTableRowImageSource> source);

typedef NS_ENUM(NSInteger, UGTableFooterAction) {
	UGTableFooterActionKeep,
	UGTableFooterActionRemove,
	UGTableFooterActionReplace,
};

typedef NS_ENUM(NSInteger, UGTableReturnAction) {
	UGTableReturnActionSubmit,
	UGTableReturnActionFocusNext,
	UGTableReturnActionResign,
};

NSInteger UGTableScreenSectionIndexForTitle(UGTableScreen *screen, NSString *title);
NSInteger UGTableScreenSectionIndexForIdentifier(UGTableScreen *screen, NSString *identifier);
NSIndexPath *UGTableScreenFocusIndexPath(UGTableScreen *screen);
NSIndexPath *UGTableScreenTextRowAfter(UGTableScreen *screen, NSIndexPath *from);
BOOL UGTableScreenTextAccepts(NSInteger limit, NSString *current, NSRange range, NSString *replacement);
CGFloat UGTableScreenTextAreaHeight(CGFloat contentHeight, CGFloat minimum, CGFloat maximum);
BOOL UGTableScreenShowsLoadFailure(BOOL loadFailed, BOOL hasRows, BOOL loading);
BOOL UGTableScreenShouldRequestMore(BOOL hasMore, BOOL hasAction, BOOL requesting, NSInteger row, NSInteger count, NSInteger threshold);
NSString *UGTableSectionStatusText(BOOL loading, NSString *loadingFooter, BOOL failed, NSString *failedFooter, BOOL empty, NSString *emptyFooter);
BOOL UGTableScreenIsSubtitled(UGTableRowKind kind, BOOL avatared);
NSString *UGTableScreenReuseIdentifier(BOOL subtitled, BOOL avatared, NSInteger titleStyle, NSInteger detailStyle);
UGTableFooterAction UGTableScreenFooterAction(CGFloat height, BOOL hasFooter, CGFloat currentHeight);
UGTableReturnAction UGTableScreenReturnAction(BOOL hasSubmit, BOOL returnsToNext, BOOL hasNext);
NSArray *UGTableScreenChoiceTitles(NSArray *options, NSInteger current);
NSString *UGTableScreenDetailText(BOOL copyable, NSString *identifier, NSString *copiedIdentifier, NSString *copiedText, NSString *detail);
BOOL UGTableScreenCanEditRow(BOOL removeControl, BOOL hasRowRemove, BOOL hasSectionRemove);
UIViewContentMode UGTableRowImageContentModeFor(id<UGTableRowImageSource> source);
BOOL UGTableScreenAlignsTextLeading(UGTableScreen *screen, UGTableRowKind kind);
BOOL UGTableScreenHighlightsLinkWhite(UGTableScreen *screen, UGTableRowKind kind);
BOOL UGTableScreenReloadsOnAppear(UGTableScreen *screen);
