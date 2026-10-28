#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"

typedef NS_ENUM(NSInteger, TGTableScreenSelection) {
	TGTableScreenSelectionNone,
	TGTableScreenSelectionCopy,
	TGTableScreenSelectionRun,
	TGTableScreenSelectionChoose
};

BOOL TGTableRowIsPlate(TGTableRowKind kind);
BOOL TGTableRowHasDisclosure(TGTableRowKind kind);
BOOL TGTableRowIsAlwaysRedrawn(TGTableRowKind kind);
CGFloat TGTableScreenRowHeight(TGTableRowKind kind, CGFloat plateHeight, CGFloat rowHeight);
CGFloat TGTableScreenDetailRowHeight(CGFloat rowHeight, NSInteger detailLines, CGFloat detailLineHeight);
CGFloat TGTableScreenHeaderHeight(NSString *header, CGFloat untitledHeight);
CGFloat TGTableScreenFooterHeight(NSString *footer, CGFloat measuredHeight, CGFloat untitledHeight);
NSIndexPath *TGTableScreenIndexPathForIdentifier(TGTableScreen *screen, NSString *identifier);
TGTableRow *TGTableScreenRowAtIndexPath(TGTableScreen *screen, NSIndexPath *indexPath);
TGTableScreenSelection TGTableScreenSelectionForRow(TGTableRow *row);
NSString *TGTableScreenCopyLine(NSString *title, NSString *value);
BOOL TGTableScreenRowChanges(TGTableScreen *from, TGTableScreen *to, NSArray **removed, NSArray **inserted, NSArray **changed);
NSIndexSet *TGTableScreenFooterChanges(TGTableScreen *from, TGTableScreen *to);
BOOL TGTableScreenRichFootersChanged(TGTableScreen *from, TGTableScreen *to);
NSArray *TGTableScreenChangedIndexPaths(TGTableScreen *from, TGTableScreen *to);
NSTimeInterval TGTableScreenCopiedIndicatorInterval(void);
BOOL TGTableScreenUsesGroupedSeparator(TGTableScreen *screen);
BOOL TGTableScreenAlignsTextLeading(TGTableScreen *screen, TGTableRowKind kind);
BOOL TGTableScreenHighlightsLinkWhite(TGTableScreen *screen, TGTableRowKind kind);
BOOL TGTableScreenReloadsOnAppear(TGTableScreen *screen);
