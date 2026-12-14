#import "TGChatIdPickerViewController.h"
#import "TGChatIdPickerListBridge.h"
#import "TGChatIdPickerModels.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatListHelpers.h"
#import "TGStorageService.h"
#import "TGChatService.h"

@interface TGChatIdPickerViewController () <TGChatIdPickerListHandler> {
	NSMutableSet *_selected;
	BOOL _confirmed;
}
@property (nonatomic, strong) TGChatIdPickerListBridge *list;
@end

@implementation TGChatIdPickerViewController

- (instancetype)init {
	TGChatIdPickerListBridge *list = [[TGChatIdPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	return self;
}

- (void)viewDidLoad {
	_selected = self.singleSelection || !self.chatIds
		? [NSMutableSet set]
		: [NSMutableSet setWithArray:self.chatIds];
	[super viewDidLoad];
}

- (NSArray *)pickerModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.chatIds.count];
	for (NSNumber *key in self.chatIds) {
		int64_t chatId = [key longLongValue];
		NSString *title = TGReplyString(self.titles[key]);
		if (!title.length)
			title = [TGChatService cachedTitleForChatId:chatId];
		[models addObject:@{@"id" : key, @"title" : title ?: @""}];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatIdPickerModels *container, NSError *error))completion {
	TGChatIdPickerModels *container = [[TGChatIdPickerModels alloc] init];
	container.models = [self pickerModels];
	completion(container, nil);
	if (!self.titles.count && self.chatIds.count) {
		__weak typeof(self) weakSelf = self;
		[TGStorageService titlesForChatIds:self.chatIds completion:^(NSDictionary *reply, TDError *error) {
			TGChatIdPickerViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			strongSelf.titles = TGReplyDictionary(reply);
			strongSelf.list.models = [strongSelf pickerModels];
			[strongSelf refreshScreen];
		}];
	}
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSNumber *key = model[@"id"];
	return [key isKindOfClass:[NSNumber class]] && [_selected containsObject:key];
}

- (void)selectModel:(NSDictionary *)model {
	NSNumber *key = model[@"id"];
	if (![key isKindOfClass:[NSNumber class]])
		return;
	if (self.singleSelection) {
		[_selected removeAllObjects];
		[_selected addObject:key];
		[self confirm];
		return;
	}
	if ([_selected containsObject:key])
		[_selected removeObject:key];
	else
		[_selected addObject:key];
	[self refreshScreen];
}

- (NSString *)pickerTitle {
	return self.title;
}

- (NSString *)promptText {
	return self.prompt.length ? self.prompt : nil;
}

- (NSString *)confirmButtonTitle {
	return self.confirmTitle.length ? self.confirmTitle : TGStr_Contacts_AddContact();
}

- (BOOL)showsConfirm {
	return !self.singleSelection;
}

- (BOOL)canConfirm {
	return !_confirmed;
}

- (void)confirm {
	if (_confirmed)
		return;
	_confirmed = YES;
	[self refreshScreen];

	NSMutableArray *picked = [NSMutableArray arrayWithCapacity:self.chatIds.count];
	for (NSNumber *key in self.chatIds)
		if ([_selected containsObject:key])
			[picked addObject:key];
	void (^confirm)(NSArray *) = self.onConfirm;
	[self dismissPicker];
	if (confirm)
		confirm(picked);
}

- (void)dismissPicker {
	UINavigationController *navigation = self.navigationController;
	if (navigation.viewControllers.count > 1) {
		[navigation popViewControllerAnimated:YES];
		return;
	}
	UIViewController *presented = navigation ?: self;
	if ([presented respondsToSelector:@selector(dismissViewControllerAnimated:completion:)])
		[presented dismissViewControllerAnimated:YES completion:nil];
	else
		[presented dismissModalViewControllerAnimated:YES];
}

@end
