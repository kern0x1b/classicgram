#import "TGTableSection.h"

@interface TGTableSection ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *header;
@property (nonatomic, copy, readwrite) NSString *footer;
@property (nonatomic, strong) NSMutableArray *mutableRows;
@property (nonatomic, strong, readwrite) NSNumber *untitledHeaderHeight;
@property (nonatomic, strong, readwrite) NSNumber *untitledFooterHeight;
@end

@implementation TGTableSection

+ (instancetype)sectionWithIdentifier:(NSString *)identifier
							   header:(NSString *)header
							   footer:(NSString *)footer {
	TGTableSection *section = [[self alloc] init];
	section.identifier = identifier;
	section.header = header;
	section.footer = footer;
	section.mutableRows = [NSMutableArray array];
	return section;
}

- (NSArray *)rows {
	return self.mutableRows;
}

- (void)addRow:(TGTableRow *)row {
	[self.mutableRows addObject:row];
}

- (void)addRows:(NSArray *)rows {
	[self.mutableRows addObjectsFromArray:rows ?: @[]];
}

- (void)overrideUntitledHeaderHeight:(CGFloat)height {
	self.untitledHeaderHeight = @(height);
}

- (void)overrideUntitledFooterHeight:(CGFloat)height {
	self.untitledFooterHeight = @(height);
}

@end
