#import "UGTableScreenLayout.h"
#import "UGGroupedMetrics.h"
#import "UGTableOption.h"

static const NSTimeInterval kUGTableScreenCopiedInterval = 1.2;

static BOOL UGTableScreenTextEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

static BOOL UGTableScreenSlotDataEqual(id<UGTableSlotData> first, id<UGTableSlotData> second) {
	return first == nil ? second == nil : [first isEqualToSlotData:second];
}

static NSIndexPath *UGTableScreenPath(NSUInteger section, NSUInteger row) {
	NSUInteger indexes[2] = {section, row};
	return [NSIndexPath indexPathWithIndexes:indexes length:2];
}

static BOOL UGTableRowContentEqual(UGTableRow *first, UGTableRow *second) {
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
		&& (first.imageSource == second.imageSource)
		&& (first.image == second.image)
		&& (first.action != nil) == (second.action != nil)
		&& (first.switchChanged != nil) == (second.switchChanged != nil)
		&& (first.choose != nil) == (second.choose != nil)
		&& (first.textChanged != nil) == (second.textChanged != nil)
		&& first.numericText == second.numericText
		&& first.secureText == second.secureText
	&& first.emailText == second.emailText
	&& first.textLimit == second.textLimit
	&& first.multilineText == second.multilineText
	&& first.centeredText == second.centeredText
	&& first.returnsToNext == second.returnsToNext
	&& first.overridesCapitalization == second.overridesCapitalization
	&& first.textCapitalization == second.textCapitalization
	&& first.textFieldStyle == second.textFieldStyle
	&& first.fillsRow == second.fillsRow
	&& first.focusesOnShow == second.focusesOnShow
	&& (first.submitAction != nil) == (second.submitAction != nil)
	&& (first.blurAction != nil) == (second.blurAction != nil)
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
		&& UGTableScreenTextEqual(first.textPrefix, second.textPrefix)
		&& UGTableScreenTextEqual(first.textValue, second.textValue)
		&& UGTableScreenTextEqual(first.placeholder, second.placeholder)
		&& UGTableScreenTextEqual(first.title, second.title)
		&& UGTableScreenTextEqual(first.detail, second.detail)
		&& UGTableScreenTextEqual(first.trailingText, second.trailingText)
		&& (first.longPressAction != nil) == (second.longPressAction != nil);
}

static NSDictionary *UGTableSectionRowIndexes(UGTableSection *section) {
	NSMutableDictionary *indexes = [NSMutableDictionary dictionary];
	for (NSUInteger rowIndex = 0; rowIndex < section.rows.count; rowIndex++) {
		NSString *identifier = ((UGTableRow *)section.rows[rowIndex]).identifier;
		if (!identifier || indexes[identifier])
			return nil;
		indexes[identifier] = @(rowIndex);
	}
	return indexes;
}

static BOOL UGTableSectionSurvivorsKeepOrder(UGTableSection *before, UGTableSection *after,
	NSDictionary *previous, NSDictionary *current) {
	NSMutableArray *kept = [NSMutableArray array];
	for (UGTableRow *row in before.rows) {
		if (current[row.identifier])
			[kept addObject:row.identifier];
	}
	NSMutableArray *survivors = [NSMutableArray array];
	for (UGTableRow *row in after.rows) {
		if (previous[row.identifier])
			[survivors addObject:row.identifier];
	}
	return [kept isEqualToArray:survivors];
}

BOOL UGTableRowIsPlate(UGTableRowKind kind) {
	return kind == UGTableRowKindAction || kind == UGTableRowKindDestructiveAction;
}

BOOL UGTableRowHasDisclosure(UGTableRowKind kind) {
	return kind == UGTableRowKindDisclosure || kind == UGTableRowKindChoice;
}

BOOL UGTableRowIsAlwaysRedrawn(UGTableRowKind kind) {
	return kind == UGTableRowKindSwitch;
}

CGFloat UGTableScreenRowHeight(UGTableRowKind kind, CGFloat plateHeight, CGFloat rowHeight) {
	return UGTableRowIsPlate(kind) ? plateHeight : rowHeight;
}

CGFloat UGTableScreenDetailRowHeight(CGFloat rowHeight, NSInteger detailLines, CGFloat detailLineHeight) {
	return detailLines > 1 ? rowHeight + detailLineHeight * (detailLines - 1) : rowHeight;
}

CGFloat UGTableScreenHeaderHeight(NSString *header, CGFloat untitledHeight) {
	return header.length ? UGGroupedHeaderHeight(header) : untitledHeight;
}

CGFloat UGTableScreenFooterHeight(NSString *footer, CGFloat measuredHeight, CGFloat untitledHeight) {
	return footer.length ? UGGroupedFooterHeight(footer, measuredHeight) : untitledHeight;
}

NSIndexPath *UGTableScreenIndexPathForIdentifier(UGTableScreen *screen, NSString *identifier) {
	NSUInteger sectionIndex = 0;
	for (UGTableSection *section in screen.sections) {
		NSUInteger rowIndex = 0;
		for (UGTableRow *row in section.rows) {
			if ([row.identifier isEqualToString:identifier])
				return UGTableScreenPath(sectionIndex, rowIndex);
			rowIndex++;
		}
		sectionIndex++;
	}
	return nil;
}

UGTableRow *UGTableScreenRowAtIndexPath(UGTableScreen *screen, NSIndexPath *indexPath) {
	if (indexPath.length != 2)
		return nil;
	NSUInteger section = [indexPath indexAtPosition:0];
	NSUInteger row = [indexPath indexAtPosition:1];
	if (section >= screen.sections.count)
		return nil;
	NSArray *rows = ((UGTableSection *)screen.sections[section]).rows;
	if (row >= rows.count)
		return nil;
	return rows[row];
}

UGTableScreenSelection UGTableScreenSelectionForRow(UGTableRow *row) {
	if (row.kind == UGTableRowKindChoice)
		return row.enabled ? UGTableScreenSelectionChoose : UGTableScreenSelectionNone;
	if (row.copyable && row.enabled)
		return UGTableScreenSelectionCopy;
	if (row.action && row.enabled)
		return UGTableScreenSelectionRun;
	return UGTableScreenSelectionNone;
}

NSString *UGTableScreenCopyLine(NSString *title, NSString *value) {
	NSCAssert(title && value, @"a copyable row has a title and a value");
	return [NSString stringWithFormat:@"%@: %@", title, value];
}

BOOL UGTableScreenRowChanges(UGTableScreen *from, UGTableScreen *to, NSArray **removed, NSArray **inserted, NSArray **changed) {
	if (!from || !to || from.sections.count != to.sections.count)
		return NO;
	NSMutableArray *removedPaths = [NSMutableArray array];
	NSMutableArray *insertedPaths = [NSMutableArray array];
	NSMutableArray *changedPaths = [NSMutableArray array];
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		UGTableSection *before = from.sections[sectionIndex];
		UGTableSection *after = to.sections[sectionIndex];
		if (!UGTableScreenTextEqual(before.identifier, after.identifier)
			|| !UGTableScreenTextEqual(before.header, after.header)
			|| !UGTableScreenSlotDataEqual(before.headerSlotData, after.headerSlotData)
			|| before.headerSlotHeight != after.headerSlotHeight
			|| (before.effectiveFooter.length > 0) != (after.effectiveFooter.length > 0))
			return NO;
		NSDictionary *previous = UGTableSectionRowIndexes(before);
		NSDictionary *current = UGTableSectionRowIndexes(after);
		if (!previous || !current || !UGTableSectionSurvivorsKeepOrder(before, after, previous, current))
			return NO;
		for (NSUInteger rowIndex = 0; rowIndex < before.rows.count; rowIndex++) {
			UGTableRow *row = before.rows[rowIndex];
			if (!current[row.identifier])
				[removedPaths addObject:UGTableScreenPath(sectionIndex, rowIndex)];
		}
		for (NSUInteger rowIndex = 0; rowIndex < after.rows.count; rowIndex++) {
			UGTableRow *row = after.rows[rowIndex];
			NSNumber *previousIndex = previous[row.identifier];
			if (!previousIndex) {
				[insertedPaths addObject:UGTableScreenPath(sectionIndex, rowIndex)];
				continue;
			}
			UGTableRow *previousRow = before.rows[previousIndex.unsignedIntegerValue];
			if (UGTableRowIsAlwaysRedrawn(row.kind) || !UGTableRowContentEqual(previousRow, row))
				[changedPaths addObject:UGTableScreenPath(sectionIndex, rowIndex)];
		}
	}
	*removed = removedPaths;
	*inserted = insertedPaths;
	*changed = changedPaths;
	return YES;
}

UGTableFooterTone UGTableScreenFooterTone(BOOL positive, BOOL negative) {
	if (negative)
		return UGTableFooterToneNegative;
	return positive ? UGTableFooterTonePositive : UGTableFooterToneNeutral;
}

NSIndexSet *UGTableScreenFooterChanges(UGTableScreen *from, UGTableScreen *to) {
	NSMutableIndexSet *changed = [NSMutableIndexSet indexSet];
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		UGTableSection *before = from.sections[sectionIndex];
		UGTableSection *after = to.sections[sectionIndex];
		if (!UGTableScreenTextEqual(before.effectiveFooter, after.effectiveFooter)
				|| before.footerPositive != after.footerPositive || before.footerNegative != after.footerNegative)
			[changed addIndex:sectionIndex];
	}
	return changed;
}

BOOL UGTableScreenFootersInPlace(UGTableScreen *from, UGTableScreen *to, UGTableStyle style) {
	return style != UGTableStylePlain || UGTableScreenFooterChanges(from, to).count == 0;
}

BOOL UGTableScreenRichFootersChanged(UGTableScreen *from, UGTableScreen *to) {
	if (from.sections.count != to.sections.count)
		return YES;
	for (NSUInteger sectionIndex = 0; sectionIndex < to.sections.count; sectionIndex++) {
		UGTableSection *before = from.sections[sectionIndex];
		UGTableSection *after = to.sections[sectionIndex];
		if (before.richFooter != after.richFooter && ![before.richFooter isEqualToAttributedString:after.richFooter])
			return YES;
	}
	return NO;
}

NSArray *UGTableScreenChangedIndexPaths(UGTableScreen *from, UGTableScreen *to) {
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	if (!UGTableScreenRowChanges(from, to, &removed, &inserted, &changed) || removed.count || inserted.count)
		return nil;
	return changed;
}

NSTimeInterval UGTableScreenCopiedIndicatorInterval(void) {
	return kUGTableScreenCopiedInterval;
}

BOOL UGTableScreenUsesGroupedSeparator(UGTableScreen *screen) {
	return screen.fidelity.separator == UGTableSeparatorGrouped;
}

UIColor *UGTableScreenBackgroundColour(UGTableScreen *screen, UIColor *fallback) {
	return screen.background ?: fallback;
}

BOOL UGTableScreenIsEmbedded(UIViewController *controller) {
	UIViewController *parent = controller.parentViewController;
	return parent && parent != controller.navigationController;
}

UIViewContentMode UGTableRowImageContentModeFor(id<UGTableRowImageSource> source) {
	if ([source respondsToSelector:@selector(rowImageContentMode)])
		return [source rowImageContentMode];
	return UIViewContentModeScaleAspectFill;
}

BOOL UGTableScreenMeasuresGroupedInset(UGTableStyle style, CGFloat width, CGFloat measuredWidth) {
	return style == UGTableStyleGrouped && width >= 1 && fabs(width - measuredWidth) >= 0.5f;
}

BOOL UGTableScreenInsetChanged(CGFloat measured, CGFloat stored) {
	return measured >= 0 && fabs(measured - stored) >= 0.5f;
}

BOOL UGTableScreenWidthChanged(CGFloat width, CGFloat laidOut) {
	return width >= 1 && fabs(width - laidOut) >= 0.5f;
}

BOOL UGTableScreenEditingEnded(BOOL wasEditing, BOOL editing) {
	return wasEditing && !editing;
}

BOOL UGTableScreenEditingChanged(BOOL wasEditing, BOOL editing) {
	return wasEditing != editing;
}

BOOL UGTableScreenHidesTrailingSeparators(UGTableStyle style, CGFloat footerHeight) {
	return style == UGTableStylePlain && footerHeight <= 0;
}

BOOL UGTableScreenShouldCancelImage(id<UGTableRowImageSource> source) {
	return source && [source respondsToSelector:@selector(rowImageDidEndDisplaying)];
}

NSArray *UGTableScreenRowsWithImages(NSArray *rows) {
	NSMutableArray *withImages = [NSMutableArray array];
	for (UGTableRow *row in rows) {
		if (row.imageSource)
			[withImages addObject:row];
	}
	return withImages;
}

NSInteger UGTableScreenSectionIndexForTitle(UGTableScreen *screen, NSString *title) {
	NSArray *sections = screen.sections;
	for (NSUInteger section = 0; section < sections.count; section++) {
		if ([((UGTableSection *)sections[section]).identifier isEqualToString:title])
			return (NSInteger)section;
	}
	return 0;
}

NSInteger UGTableScreenSectionIndexForIdentifier(UGTableScreen *screen, NSString *identifier) {
	NSArray *sections = screen.sections;
	for (NSUInteger section = 0; section < sections.count; section++) {
		if ([((UGTableSection *)sections[section]).identifier isEqualToString:identifier])
			return (NSInteger)section;
	}
	return -1;
}

NSIndexPath *UGTableScreenFocusIndexPath(UGTableScreen *screen) {
	for (NSUInteger section = 0; section < screen.sections.count; section++) {
		NSArray *rows = ((UGTableSection *)screen.sections[section]).rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			if (((UGTableRow *)rows[index]).focusesOnShow)
				return [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
		}
	}
	return nil;
}

NSIndexPath *UGTableScreenTextRowAfter(UGTableScreen *screen, NSIndexPath *from) {
	if (!from)
		return nil;
	for (NSUInteger section = (NSUInteger)from.section; section < screen.sections.count; section++) {
		NSArray *rows = ((UGTableSection *)screen.sections[section]).rows;
		NSUInteger start = section == (NSUInteger)from.section ? (NSUInteger)from.row + 1 : 0;
		for (NSUInteger index = start; index < rows.count; index++) {
			if (((UGTableRow *)rows[index]).kind == UGTableRowKindText)
				return [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
		}
	}
	return nil;
}

BOOL UGTableScreenTextAccepts(NSInteger limit, NSString *current, NSRange range, NSString *replacement) {
	if (limit <= 0)
		return YES;
	if (range.location > current.length)
		return NO;
	NSString *next = [current stringByReplacingCharactersInRange:range withString:replacement];
	return next.length <= (NSUInteger)limit;
}

CGFloat UGTableScreenTextAreaHeight(CGFloat contentHeight, CGFloat minimum, CGFloat maximum) {
	return MIN(MAX(contentHeight, minimum), maximum);
}

BOOL UGTableScreenShowsLoadFailure(BOOL loadFailed, BOOL hasRows, BOOL loading) {
	return loadFailed && !hasRows && !loading;
}

BOOL UGTableScreenShouldRequestMore(BOOL hasMore, BOOL hasAction, BOOL requesting, NSInteger row, NSInteger count, NSInteger threshold) {
	return hasMore && hasAction && !requesting && row >= count - threshold;
}

NSString *UGTableSectionStatusText(BOOL loading, NSString *loadingFooter, BOOL failed, NSString *failedFooter, BOOL empty, NSString *emptyFooter) {
	if (loading && loadingFooter)
		return loadingFooter;
	if (failed && failedFooter)
		return failedFooter;
	if (empty && emptyFooter)
		return emptyFooter;
	return nil;
}

BOOL UGTableScreenIsSubtitled(UGTableRowKind kind, BOOL avatared) {
	return kind == UGTableRowKindSubtitle || kind == UGTableRowKindImage || avatared;
}

NSString *UGTableScreenReuseIdentifier(BOOL subtitled, BOOL avatared, NSInteger titleStyle, NSInteger detailStyle) {
	if (!subtitled)
		return @"row";
	return [NSString stringWithFormat:@"%@.%ld.%ld", avatared ? @"source" : @"subtitle", (long)titleStyle, (long)detailStyle];
}

UGTableFooterAction UGTableScreenFooterAction(CGFloat height, BOOL hasFooter, CGFloat currentHeight) {
	if (height <= 0)
		return hasFooter ? UGTableFooterActionRemove : UGTableFooterActionKeep;
	if (hasFooter && fabs(currentHeight - height) < 0.5f)
		return UGTableFooterActionKeep;
	return UGTableFooterActionReplace;
}

UGTableReturnAction UGTableScreenReturnAction(BOOL hasSubmit, BOOL returnsToNext, BOOL hasNext) {
	if (hasSubmit)
		return UGTableReturnActionSubmit;
	if (returnsToNext && hasNext)
		return UGTableReturnActionFocusNext;
	return UGTableReturnActionResign;
}

NSArray *UGTableScreenChoiceTitles(NSArray *options, NSInteger current) {
	NSMutableArray *titles = [NSMutableArray array];
	for (NSUInteger index = 0; index < options.count; index++) {
		UGTableOption *option = options[index];
		[titles addObject:option.value == current ? [option.title stringByAppendingString:@" ✓"] : option.title];
	}
	return titles;
}

NSString *UGTableScreenDetailText(BOOL copyable, NSString *identifier, NSString *copiedIdentifier, NSString *copiedText, NSString *detail) {
	if (copyable && [identifier isEqualToString:copiedIdentifier])
		return copiedText;
	return detail;
}

BOOL UGTableScreenCanEditRow(BOOL removeControl, BOOL hasRowRemove, BOOL hasSectionRemove) {
	return !removeControl && (hasRowRemove || hasSectionRemove);
}

CGFloat UGTableScreenGroupedInset(CGFloat cellOriginX, CGFloat contentWidth, CGFloat tableWidth) {
	if (tableWidth < 1)
		return -1;
	if (cellOriginX >= 1)
		return cellOriginX;
	if (contentWidth < 1)
		return -1;
	return MAX(0, floor((tableWidth - contentWidth) / 2) - 1);
}

BOOL UGTableScreenAlignsTextLeading(UGTableScreen *screen, UGTableRowKind kind) {
	return screen.fidelity.alignment == UGTableAlignmentLeading && !UGTableRowIsPlate(kind);
}

BOOL UGTableScreenHighlightsLinkWhite(UGTableScreen *screen, UGTableRowKind kind) {
	return screen.fidelity.linkHighlight == UGTableLinkHighlightWhite && kind == UGTableRowKindLink;
}

BOOL UGTableScreenReloadsOnAppear(UGTableScreen *screen) {
	return screen.fidelity.appear == UGTableAppearReload;
}
