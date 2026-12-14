#import "TDError.h"
#import "TDUser.h"
#import "TGStoryContactPicker.h"
#import "TGStoryContactPickerListBridge.h"
#import "TGStoryContactPickerModels.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "UIViewController+TGListPopover.h"

@interface TGStoryContactPicker () <TGStoryContactPickerListHandler>
@property (nonatomic, strong) NSMutableSet *selected;
@property (nonatomic, strong) TGStoryContactPickerListBridge *list;
@end

@implementation TGStoryContactPicker

+ (void)presentFrom:(UIViewController *)host
		 anchorRect:(CGRect)anchorRect
		 anchorView:(UIView *)anchorView
			  title:(NSString *)title
		preselected:(NSArray *)preselected
			 picked:(void (^)(NSArray *userIds))picked {
	if (host == nil)
		return;
	TGStoryContactPicker *picker = [[TGStoryContactPicker alloc] init];
	picker.title = title.length > 0 ? title : TGStr_Story_Privacy_CategorySelectedContacts();
	picker.preselected = preselected;
	picker.onPicked = picked;
	UINavigationController *navigation =
		[[UINavigationController alloc] initWithRootViewController:picker];
	[host tg_presentListController:navigation fromRect:anchorRect inView:anchorView];
}

- (instancetype)init {
	TGStoryContactPickerListBridge *list = [[TGStoryContactPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_selected = [[NSMutableSet alloc] init];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	for (id value in self.preselected) {
		if ([value respondsToSelector:@selector(longLongValue)])
			[self.selected addObject:[NSNumber numberWithLongLong:[value longLongValue]]];
	}
}

- (NSString *)pickerTitle {
	return self.title;
}

- (void)cancelPicker {
	void (^picked)(NSArray *) = self.onPicked;
	self.onPicked = nil;
	[self tg_dismissListControllerAnimated:YES completion:^{
		if (picked != nil)
			picked(nil);
	}];
}

- (void)donePicker {
	void (^picked)(NSArray *) = self.onPicked;
	self.onPicked = nil;
	NSArray *ids = [self.selected allObjects];
	[self tg_dismissListControllerAnimated:YES completion:^{
		if (picked != nil)
			picked(ids);
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGStoryContactPickerModels *container, NSError *error))completion {
	__weak TGStoryContactPicker *weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGStoryContactPicker *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error || ![users isKindOfClass:[NSArray class]]) {
			completion(nil, [NSError errorWithDomain:@"TGStoryContactPicker" code:error ? error.code : 0 userInfo:nil]);
			return;
		}
		TGStoryContactPickerModels *container = [[TGStoryContactPickerModels alloc] init];
		container.models = [users copy];
		completion(container, nil);
	}];
}

- (BOOL)isSelectedModel:(TDUser *)model {
	return [self.selected containsObject:@(model.identifier)];
}

- (void)selectModel:(TDUser *)model {
	[self toggleContactId:@(model.identifier)];
}

- (void)toggleContactId:(NSNumber *)identifier {
	if ([self.selected containsObject:identifier])
		[self.selected removeObject:identifier];
	else
		[self.selected addObject:identifier];
	[self refreshScreen];
}

@end
