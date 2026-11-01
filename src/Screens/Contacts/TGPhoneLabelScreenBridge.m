#import "TGPhoneLabelScreenBridge.h"
#import "TGPhoneLabelContent.h"

@interface TGPhoneLabelRow : NSObject <TGPhoneLabelItem>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGPhoneLabelRow

@end

@implementation TGPhoneLabelScreenBridge {
	NSArray *_labels;
	NSString *_selected;
}

- (instancetype)initWithLabels:(NSArray *)labels selected:(NSString *)selected {
	self = [super init];
	if (self) {
		_labels = labels ?: @[];
		_selected = [selected copy];
	}
	return self;
}

- (TGPhoneLabelContent *)content {
	NSMutableArray *items = [NSMutableArray array];
	for (NSString *label in _labels) {
		TGPhoneLabelRow *row = [[TGPhoneLabelRow alloc] init];
		row.title = label;
		row.selected = [label isEqualToString:_selected];
		[items addObject:row];
	}
	TGPhoneLabelContent *content = [[TGPhoneLabelContent alloc] init];
	content.labels = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

@end
