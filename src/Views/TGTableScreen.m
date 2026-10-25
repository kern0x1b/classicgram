#import "TGTableScreen.h"

@interface TGTableScreen ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *copiedText;
@property (nonatomic, strong) NSMutableArray *mutableSections;
@end

@implementation TGTableScreen

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText {
	TGTableScreen *screen = [[self alloc] init];
	screen.title = title;
	screen.copiedText = copiedText;
	screen.mutableSections = [NSMutableArray array];
	return screen;
}

- (NSArray *)sections {
	return self.mutableSections;
}

- (void)addSection:(TGTableSection *)section {
	[self.mutableSections addObject:section];
}

@end
