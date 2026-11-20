#import "TGProfileAudioListBridge.h"
#import "TGProfileAudioFields.h"

@implementation TGProfileAudioListItem

@end

@implementation TGProfileAudioListBridge

- (TGProfileAudioContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDAudio *model in self.models) {
		TGProfileAudioListItem *item = [[TGProfileAudioListItem alloc] init];
		item.model = model;
		item.identifier = (long long)position;
		item.subtitle = TGProfileAudioSubtitle(model);
		item.title = TGProfileAudioTitle(model);
		[items addObject:item];
		position++;
	}
	TGProfileAudioContent *content = [[TGProfileAudioContent alloc] init];
	content.songs = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGProfileAudioListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)songsFooter {
	return [self.handler songsFooter];
}

- (void)addTapped {
	[self.handler addTapped];
}

- (void)moveSongFrom:(NSInteger)from to:(NSInteger)to {
	[self.handler moveSongFrom:from to:to];
}

- (void)removeSongAt:(NSInteger)value {
	[self.handler removeSongAt:value];
}

@end
