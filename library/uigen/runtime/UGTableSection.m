#import "UGTableSection.h"

@interface UGTableSection ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *header;
@property (nonatomic, copy, readwrite) NSString *footer;
@property (nonatomic, strong) NSMutableArray *mutableRows;
@property (nonatomic, strong, readwrite) NSNumber *untitledHeaderHeight;
@property (nonatomic, strong, readwrite) NSNumber *untitledFooterHeight;
@end

@implementation UGTableSection

+ (instancetype)sectionWithIdentifier:(NSString *)identifier
							   header:(NSString *)header
							   footer:(NSString *)footer {
	UGTableSection *section = [[self alloc] init];
	section.identifier = identifier;
	section.header = header;
	section.footer = footer;
	section.mutableRows = [NSMutableArray array];
	return section;
}

- (NSArray *)rows {
	return self.mutableRows;
}

- (void)addRow:(UGTableRow *)row {
	[self.mutableRows addObject:row];
}

- (void)addRows:(NSArray *)rows {
	[self.mutableRows addObjectsFromArray:rows ?: @[]];
}

- (NSString *)statusText {
	if (self.loading && self.loadingFooter)
		return self.loadingFooter;
	if (self.loadFailed && self.loadFailedFooter)
		return self.loadFailedFooter;
	if (!self.mutableRows.count && self.emptyFooter)
		return self.emptyFooter;
	return nil;
}

- (NSString *)effectiveFooter {
	return [self statusText] ?: self.footer;
}

- (void)removeRowAtIndex:(NSInteger)index {
	[self.mutableRows removeObjectAtIndex:(NSUInteger)index];
}

- (void)moveRowFromIndex:(NSInteger)from toIndex:(NSInteger)to {
	UGTableRow *row = self.mutableRows[(NSUInteger)from];
	[self.mutableRows removeObjectAtIndex:(NSUInteger)from];
	[self.mutableRows insertObject:row atIndex:(NSUInteger)to];
}

- (void)overrideUntitledHeaderHeight:(CGFloat)height {
	self.untitledHeaderHeight = @(height);
}

- (void)overrideUntitledFooterHeight:(CGFloat)height {
	self.untitledFooterHeight = @(height);
}

@end
