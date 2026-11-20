#import "TGGroupCallListBridge.h"
#import "TGGroupCallInfo.h"
#import "TGGroupCallFields.h"

@implementation TGGroupCallListItem

@end

@implementation TGGroupCallListBridge

- (TGGroupCallContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGGroupCallSpeaker *model in self.models) {
		TGGroupCallListItem *item = [[TGGroupCallListItem alloc] init];
		item.model = model;
		item.image = TGGroupCallImage(model);
		item.name = TGGroupCallName(model.name);
		item.senderId = model.senderId;
		item.subtitle = TGGroupCallSubtitle(model);
		[items addObject:item];
	}
	TGGroupCallContent *content = [[TGGroupCallContent alloc] init];
	content.speakers = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGroupCallListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)callTitle {
	return [self.handler callTitle];
}

- (NSString *)callStatus {
	return [self.handler callStatus];
}

- (BOOL)callIsLive {
	return [self.handler callIsLive];
}

- (NSString *)speakersFooter {
	return [self.handler speakersFooter];
}

@end
