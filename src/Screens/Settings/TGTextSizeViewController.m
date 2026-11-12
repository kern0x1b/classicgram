#import "TGTextSizeViewController.h"
#import "TGTextSizeContent.h"
#import "TGTheme.h"
#import "TGStrings.h"

@interface TGTextSizeRow : NSObject <TGTextSizeItem>

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSInteger step;
@property (nonatomic, assign) BOOL checked;

@end

@implementation TGTextSizeRow

@end

@interface TGTextSizeViewController () <TGTextSizeBridge>

@end

@implementation TGTextSizeViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGTextSizeContent *)content {
	NSArray *sizes = [TGTheme messageFontSizes];
	NSUInteger current = [TGTheme shared].messageFontStep;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:sizes.count];
	for (NSUInteger index = 0; index < sizes.count; index++) {
		TGTextSizeRow *row = [[TGTextSizeRow alloc] init];
		row.rowId = [NSString stringWithFormat:@"size.%lu", (unsigned long)index];
		row.title = [NSString stringWithFormat:@"%.0f %@", [sizes[index] floatValue], TGStr_ChatSettings_TextSizeUnits()];
		row.step = (NSInteger)index;
		row.checked = index == current;
		[rows addObject:row];
	}
	TGTextSizeContent *content = [[TGTextSizeContent alloc] init];
	content.sizeRows = rows;
	return content;
}

- (void)selectItem:(id<TGTextSizeItem>)item {
	[TGTheme shared].messageFontStep = (NSUInteger)item.step;
}

@end
