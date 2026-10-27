#import "TGTableScreenLayout.h"
#import "TGGroupedMetrics.h"

static const NSTimeInterval kTGTableScreenCopiedInterval = 1.2;
static const CGFloat kTGTableScreenExtraDetailLineHeight = 12;

static BOOL TGTableScreenTextEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

static BOOL TGTableScreenSlotDataEqual(id<TGTableSlotData> first, id<TGTableSlotData> second) {
	return first == nil ? second == nil : [first isEqualToSlotData:second];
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
		&& first.titleLines == second.titleLines
		&& first.detailLines == second.detailLines
		&& first.disclosed == second.disclosed
		&& first.detailTone == second.detailTone
		&& first.checked == second.checked
			&& first.marked == second.marked
			&& (first.markerAction != nil) == (second.markerAction != nil)
		&& first.avatarUserId == second.avatarUserId
		&& first.avatarChatId == second.avatarChatId
		&& first.avatarIsChat == second.avatarIsChat
		&& (first.image == second.image)
		&& (first.action != nil) == (second.action != nil)
		&& (first.switchChanged != nil) == (second.switchChanged != nil)
		&& (first.choose != nil) == (second.choose != nil)
		&& (first.textChanged != nil) == (second.textChanged != nil)
		&& first.numericText == second.numericText
		&& first.secureText == second.secureText
	&& first.emailText == second.emailText
	&& first.textLimit == second.textLimit
	&& first.returnsToNext == second.returnsToNext
	&& first.fillsRow == second.fillsRow
	&& first.focusesOnShow == second.focusesOnShow
	&& (first.submitAction != nil) == (second.submitAction != nil)
		&& first.titleColumn == second.titleColumn
		&& first.removeControl == second.removeControl
		&& (first.removeAction != nil) == (second.removeAction != nil)
		&& first.disabled == second.disabled
		&& first.exactText == second.exactText
		&& first.textSanitizer == second.textSanitizer
		&& first.debounceDelay == second.debounceDelay
		&& (first.debounceAction != nil) == (second.debounceAction != nil)
		&& first.componentHeight == second.componentHeight
		&& (first.componentData == nil ? second.componentData == nil : [first.componentData isEqualToSlotData:second.componentData])
		&& TGTableScreenTextEqual(first.textPrefix, second.textPrefix)
		&& TGTableScreenTextEqual(first.textValue, second.textValue)
		&& TGTableScreenTextEqual(first.placeholder, second.placeholder)
		&& TGTableScreenTextEqual(first.title, second.title)
		&& TGTableScreenTextEqual(first.detail, second.detail)
		&& TGTableScreenTextEqual(first.trailingText, second.trailingText)
		&& (first.longPressAction != nil) == (second.longPressAction != nil);
}

static NSDictionary *TGTableSectionRowIndexes(TGTableSection *section) {
	NSMutableDictionary *indexes = [NSMutableDictionary dictionary];
	for (NSUInteger rowIndex = 0; rowIndex < section.rows.count; rowIndex++) {
		NSString *identifier = ((TGTableRow *)section.rows[rowIndex]).identifier;
		if (!identifier || indexes[identifier])
			return nil;
		indexes[identifier] = @(rowIndex);
	}
	return indexes;
}

static BOOL TGTableSectionSurvivorsKeepOrder(TGTableSection *before, TGTableSection *after,
	NSDictionary *previous, NSDictionary *current) {
	NSMutableArray *kept = [NSMutableArray array];
	for (TGTableRow *row in before.rows) {
		if (current[row.identifier])
			[kept addObject:row.identifier];
	}
	NSMutableArray *survivors = [NSMutableArray array];
	for (TGTableRow *row in after.rows) {
		if (previous[row.identifier])
			[survivors addObject:row.identifier];
	}
	return [kept isEqualToArray:survivors];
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

BOOL TGTableScreenRowChanges(TGTableScreen *from, TGTableScreen *to, NSArray **removed, NSArray **inserted, NSArray **changed) {
	if (!from || !to || from.sections.count != to.sections.count)
		return NO;
	NSMutableArray *removedPaths = [NSMutableArray array];
	NSMutableArray *insertedPaths = [NSMutableArray array];
	NSMutableArray *changedPaths = [NSMutableArray array];
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		TGTableSection *before = from.sections[sectionIndex];
		TGTableSection *after = to.sections[sectionIndex];
		if (!TGTableScreenTextEqual(before.identifier, after.identifier)
			|| !TGTableScreenTextEqual(before.header, after.header)
			|| !TGTableScreenSlotDataEqual(before.headerSlotData, after.headerSlotData)
			|| before.headerSlotHeight != after.headerSlotHeight
			|| (before.effectiveFooter.length > 0) != (after.effectiveFooter.length > 0))
			return NO;
		NSDictionary *previous = TGTableSectionRowIndexes(before);
		NSDictionary *current = TGTableSectionRowIndexes(after);
		if (!previous || !current || !TGTableSectionSurvivorsKeepOrder(before, after, previous, current))
			return NO;
		for (NSUInteger rowIndex = 0; rowIndex < before.rows.count; rowIndex++) {
			TGTableRow *row = before.rows[rowIndex];
			if (!current[row.identifier])
				[removedPaths addObject:TGTableScreenPath(sectionIndex, rowIndex)];
		}
		for (NSUInteger rowIndex = 0; rowIndex < after.rows.count; rowIndex++) {
			TGTableRow *row = after.rows[rowIndex];
			NSNumber *previousIndex = previous[row.identifier];
			if (!previousIndex) {
				[insertedPaths addObject:TGTableScreenPath(sectionIndex, rowIndex)];
				continue;
			}
			TGTableRow *previousRow = before.rows[previousIndex.unsignedIntegerValue];
			if (TGTableRowIsAlwaysRedrawn(row.kind) || !TGTableRowContentEqual(previousRow, row))
				[changedPaths addObject:TGTableScreenPath(sectionIndex, rowIndex)];
		}
	}
	*removed = removedPaths;
	*inserted = insertedPaths;
	*changed = changedPaths;
	return YES;
}

NSIndexSet *TGTableScreenFooterChanges(TGTableScreen *from, TGTableScreen *to) {
	NSMutableIndexSet *changed = [NSMutableIndexSet indexSet];
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		TGTableSection *before = from.sections[sectionIndex];
		TGTableSection *after = to.sections[sectionIndex];
		if (!TGTableScreenTextEqual(before.effectiveFooter, after.effectiveFooter) || before.footerPositive != after.footerPositive)
			[changed addIndex:sectionIndex];
	}
	return changed;
}

BOOL TGTableScreenRichFootersChanged(TGTableScreen *from, TGTableScreen *to) {
	if (from.sections.count != to.sections.count)
		return YES;
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		TGTableSection *before = from.sections[sectionIndex];
		TGTableSection *after = to.sections[sectionIndex];
		if (before.richFooter != after.richFooter && ![before.richFooter isEqualToAttributedString:after.richFooter])
			return YES;
	}
	return NO;
}

NSArray *TGTableScreenChangedIndexPaths(TGTableScreen *from, TGTableScreen *to) {
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	if (!TGTableScreenRowChanges(from, to, &removed, &inserted, &changed) || removed.count || inserted.count)
		return nil;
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
