#import "TGNotificationSoundsListBridge.h"
#import "TDNotificationSound.h"
#import "TGSoundFields.h"

@implementation TGNotificationSoundsListItem

@end

@implementation TGNotificationSoundsListBridge

- (TGNotificationSoundsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDNotificationSound *model in self.models) {
		TGNotificationSoundsListItem *item = [[TGNotificationSoundsListItem alloc] init];
		item.model = model;
		item.soundId = model.identifier;
		item.title = TGSoundTitle(model);
		item.trailing = TGSoundDuration(model);
		[items addObject:item];
	}
	TGNotificationSoundsContent *content = [[TGNotificationSoundsContent alloc] init];
	content.sounds = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGNotificationSoundsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGNotificationSoundsItem>)item {
	[self.handler selectModel:((TGNotificationSoundsListItem *)item).model];
}

- (void)longPressItem:(id<TGNotificationSoundsItem>)item {
	[self.handler longPressModel:((TGNotificationSoundsListItem *)item).model];
}

- (NSString *)soundsFooter {
	return [self.handler soundsFooter];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)loadFailedNotice {
	return [self.handler loadFailedNotice];
}

@end
