#import "TGTopicComposeViewController.h"
#import "TGTopicComposeContent.h"
#import "TGTopicColourSwatchData.h"
#import "TGStrings.h"

// The swatch row: one item holding the colours and the selected index into them.
@interface TGTopicComposeSwatchRow : NSObject <TGTopicComposeItem>

@property (nonatomic, strong) id colours;
@property (nonatomic, assign) NSInteger selectedIndex;

@end

@implementation TGTopicComposeSwatchRow

@end

@interface TGTopicComposeViewController () <TGTopicComposeBridge>

@property (nonatomic, copy) NSString *nameText;
@property (nonatomic, assign) BOOL created;

@end

@implementation TGTopicComposeViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	_colours = @[];
	_nameText = @"";
	return self;
}

- (NSInteger)selectedIndex {
	NSUInteger index = [self.colours indexOfObject:@(self.selectedColour)];
	return index == NSNotFound ? 0 : (NSInteger)index;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGTopicComposeContent *)content {
	TGTopicComposeSwatchRow *row = [[TGTopicComposeSwatchRow alloc] init];
	row.colours = self.colours ?: @[];
	row.selectedIndex = self.selectedIndex;
	TGTopicComposeContent *content = [[TGTopicComposeContent alloc] init];
	content.swatchRows = @[ row ];
	return content;
}

- (NSString *)nameValue {
	return self.nameText;
}

- (void)nameChanged:(NSString *)value {
	self.nameText = value ?: @"";
}

- (void)changeItem:(id<TGTopicComposeItem>)item value:(NSInteger)value {
	if (value < 0 || value >= (NSInteger)self.colours.count)
		return;
	self.selectedColour = [self.colours[value] integerValue];
	[self refreshScreen];
}

- (NSString *)trimmedName {
	return [self.nameText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (BOOL)canCreate {
	return !self.created && self.trimmedName.length > 0;
}

- (void)create {
	// The spec disables the button through canCreate; the call is only made while it is enabled.
	NSString *name = self.trimmedName;
	self.created = YES;
	[self refreshScreen];
	[self.view endEditing:YES];
	if (self.onCreate)
		self.onCreate(name, self.selectedColour);
}

@end
