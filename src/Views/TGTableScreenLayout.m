#import "TGTableScreenLayout.h"
#import "TGGroupedMetrics.h"

static const NSTimeInterval kTGTableScreenCopiedInterval = 1.2;
static const CGFloat kTGTableScreenExtraDetailLineHeight = 12;

static BOOL TGTableScreenTextEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

static NSIndexPath *TGTableScreenPath(NSUInteger section, NSUInteger row) {
	NSUInteger indexes[2] = {section, row};
	return [NSIndexPath indexPathWithIndexes:indexes length:2];
}

static BOOL TGTableRowContentEqual(TGTableRow *first, TGTableRow *second) {
	return first.kind == second.kind
		&& first.tone == second.tone
		&& first.enabled == second.enabled
		&& first.on == second.on
		&& first.copyable == second.copyable
		&& first.titleStyle == second.titleStyle
		&& first.detailStyle == second.detailStyle
		&& first.detailLines == second.detailLines
		&& first.disclosed == second.disclosed
		&& first.avatarUserId == second.avatarUserId
		&& (first.image == second.image)
		&& (first.action != nil) == (second.action != nil)
		&& (first.switchChanged != nil) == (second.switchChanged != nil)
		&& (first.choose != nil) == (second.choose != nil)
		&& TGTableScreenTextEqual(first.title, second.title)
		&& TGTableScreenTextEqual(first.detail, second.detail);
}

BOOL TGTableRowIsPlate(TGTableRowKind kind) {
	return kind == TGTableRowKindAction || kind == TGTableRowKindDestructiveAction;
}

BOOL TGTableRowHasDisclosure(TGTableRowKind kind) {
	return kind == TGTableRowKindDisclosure || kind == TGTableRowKindChoice;
}

BOOL TGTableRowIsAlwaysRedrawn(TGTableRowKind kind) {
	return kind == TGTableRowKindSwitch;
}

CGFloat TGTableScreenRowHeight(TGTableRowKind kind, CGFloat plateHeight, CGFloat rowHeight) {
	return TGTableRowIsPlate(kind) ? plateHeight : rowHeight;
}

CGFloat TGTableScreenDetailRowHeight(CGFloat rowHeight, NSInteger detailLines) {
	return detailLines > 1 ? rowHeight + kTGTableScreenExtraDetailLineHeight * (detailLines - 1) : rowHeight;
}

CGFloat TGTableScreenHeaderHeight(NSString *header, CGFloat untitledHeight) {
	return header.length ? TGGroupedHeaderHeight(header) : untitledHeight;
}

CGFloat TGTableScreenFooterHeight(NSString *footer, CGFloat measuredHeight, CGFloat untitledHeight) {
	return footer.length ? TGGroupedFooterHeight(footer, measuredHeight) : untitledHeight;
}

NSIndexPath *TGTableScreenIndexPathForIdentifier(TGTableScreen *screen, NSString *identifier) {
	NSUInteger sectionIndex = 0;
	for (TGTableSection *section in screen.sections) {
		NSUInteger rowIndex = 0;
		for (TGTableRow *row in section.rows) {
			if ([row.identifier isEqualToString:identifier])
				return TGTableScreenPath(sectionIndex, rowIndex);
			rowIndex++;
		}
		sectionIndex++;
	}
	return nil;
}

TGTableRow *TGTableScreenRowAtIndexPath(TGTableScreen *screen, NSIndexPath *indexPath) {
	if (indexPath.length != 2)
		return nil;
	NSUInteger section = [indexPath indexAtPosition:0];
	NSUInteger row = [indexPath indexAtPosition:1];
	if (section >= screen.sections.count)
		return nil;
	NSArray *rows = ((TGTableSection *)screen.sections[section]).rows;
	if (row >= rows.count)
		return nil;
	return rows[row];
}

TGTableScreenSelection TGTableScreenSelectionForRow(TGTableRow *row) {
	if (row.kind == TGTableRowKindChoice)
		return TGTableScreenSelectionChoose;
	if (row.copyable && row.enabled)
		return TGTableScreenSelectionCopy;
	if (row.action && row.enabled)
		return TGTableScreenSelectionRun;
	return TGTableScreenSelectionNone;
}

NSString *TGTableScreenCopyLine(NSString *title, NSString *value) {
	NSCAssert(title && value, @"a copyable row has a title and a value");
	return [NSString stringWithFormat:@"%@: %@", title, value];
}

NSArray *TGTableScreenChangedIndexPaths(TGTableScreen *from, TGTableScreen *to) {
	if (!from || !to || from.sections.count != to.sections.count)
		return nil;
	NSMutableArray *changed = [NSMutableArray array];
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		TGTableSection *before = from.sections[sectionIndex];
		TGTableSection *after = to.sections[sectionIndex];
		if (!TGTableScreenTextEqual(before.identifier, after.identifier)
			|| !TGTableScreenTextEqual(before.header, after.header)
			|| !TGTableScreenTextEqual(before.footer, after.footer)
			|| before.rows.count != after.rows.count)
			return nil;
		for (NSUInteger rowIndex = 0; rowIndex < after.rows.count; rowIndex++) {
			TGTableRow *previous = before.rows[rowIndex];
			TGTableRow *current = after.rows[rowIndex];
			if (!TGTableScreenTextEqual(previous.identifier, current.identifier))
				return nil;
			if (TGTableRowIsAlwaysRedrawn(current.kind) || !TGTableRowContentEqual(previous, current))
				[changed addObject:TGTableScreenPath(sectionIndex, rowIndex)];
		}
	}
	return changed;
}

NSTimeInterval TGTableScreenCopiedIndicatorInterval(void) {
	return kTGTableScreenCopiedInterval;
}

BOOL TGTableScreenUsesGroupedSeparator(TGTableScreen *screen) {
	return screen.fidelity.separator == TGTableSeparatorGrouped;
}

BOOL TGTableScreenAlignsTextLeading(TGTableScreen *screen, TGTableRowKind kind) {
	return screen.fidelity.alignment == TGTableAlignmentLeading && !TGTableRowIsPlate(kind);
}

BOOL TGTableScreenHighlightsLinkWhite(TGTableScreen *screen, TGTableRowKind kind) {
	return screen.fidelity.linkHighlight == TGTableLinkHighlightWhite && kind == TGTableRowKindLink;
}

BOOL TGTableScreenReloadsOnAppear(TGTableScreen *screen) {
	return screen.fidelity.appear == TGTableAppearReload;
}
