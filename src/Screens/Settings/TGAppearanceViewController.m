#import "TGAppearanceViewController.h"
#import "TGAppearanceListBridge.h"
#import "TGAppearanceModels.h"
#import "TGAppearanceRowFields.h"
#import "TGChatListLayoutController.h"
#import "TGChatListLayoutScreenBridge.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGStickersViewController.h"
#import "RootViewController.h"
#import "TGTextSizeViewController.h"
#import "TGWallpaperViewController.h"

@interface TGAppearanceViewController () <TGAppearanceListHandler>
@property (nonatomic, strong) TGAppearanceListBridge *list;
@end

@implementation TGAppearanceViewController

- (instancetype)init {
	TGAppearanceListBridge *list = [[TGAppearanceListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (NSDictionary *)rowWithIdentifier:(NSString *)identifier value:(BOOL)value {
	return @{@"identifier": identifier, @"value": @(value)};
}

- (void)loadModelsWithCompletion:(void (^)(TGAppearanceModels *container, NSError *error))completion {
	NSDictionary *models = @{
		@"backgroundRows": @[
			[self rowWithIdentifier:@"background.wallpaper" value:NO],
		],
		@"messageRows": @[
			[self rowWithIdentifier:@"message.text_size" value:NO],
			[self rowWithIdentifier:@"message.stickers" value:NO],
		],
		@"chatRows": @[
			[self rowWithIdentifier:@"chats.layout" value:NO],
			[self rowWithIdentifier:@"chats.stories" value:[TGPreferenceFlags storiesEnabled]],
			[self rowWithIdentifier:@"chats.saved_list" value:[TGPreferences savedMessagesShowsTopics]],
			[self rowWithIdentifier:@"chats.calls_tab" value:[RootViewController callsTabEnabled]],
		],
	};
	TGAppearanceModels *container = [[TGAppearanceModels alloc] init];
	container.backgroundRows = models[@"backgroundRows"];
	container.messageRows = models[@"messageRows"];
	container.chatRows = models[@"chatRows"];
	completion(container, nil);
}

- (void)selectBackgroundRowsModel:(NSDictionary *)model {
	[self openRow:model];
}

- (void)selectMessageRowsModel:(NSDictionary *)model {
	[self openRow:model];
}

- (void)selectChatRowsModel:(NSDictionary *)model {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	if ([identifier isEqualToString:@"chats.layout"]) {
		TGChatListLayoutController *controller = [[TGChatListLayoutController alloc] initWithBridge:[[TGChatListLayoutScreenBridge alloc] init]];
		[self.navigationController pushViewController:controller animated:YES];
	}
}

- (void)openRow:(NSDictionary *)model {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	if ([identifier isEqualToString:@"background.wallpaper"]) {
		[self.navigationController pushViewController:[[TGWallpaperViewController alloc] init] animated:YES];
	} else if ([identifier isEqualToString:@"message.text_size"]) {
		[self.navigationController pushViewController:[[TGTextSizeViewController alloc] init] animated:YES];
	} else if ([identifier isEqualToString:@"message.stickers"]) {
		[self.navigationController pushViewController:[[TGStickersViewController alloc] initWithPage:TGStickersPageRoot] animated:YES];
	}
}

- (void)setBackgroundRowsModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)setMessageRowsModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)setChatRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	if ([identifier isEqualToString:@"chats.stories"]) {
		[TGPreferenceFlags setStoriesEnabled:on];
	} else if ([identifier isEqualToString:@"chats.saved_list"]) {
		[TGPreferences setSavedMessagesShowsTopics:on];
	} else if ([identifier isEqualToString:@"chats.calls_tab"]) {
		[RootViewController setCallsTabEnabled:on];
	}
}

@end
