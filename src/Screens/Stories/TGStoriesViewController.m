#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TGStoriesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLazyFramework.h"

#import <AVFoundation/AVFoundation.h>
#import <MobileCoreServices/MobileCoreServices.h>

#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGTheme.h"
#import "TGDateUtils.h"
#import "TGImageDecode.h"
#import "TGReactionPickerView.h"
#import "RootViewController.h"
#import "TGStoryAreaEditorViewController.h"
#import "TGStoryHelpers.h"
#import "TGStoryTextViewController.h"

#import "TGStoryContactPicker.h"
#import "TGStoryViewersViewController.h"
#import "TGStoryListViewController.h"
#import "TGStoryMenuViewController.h"

#import "TGStoryPage.h"
#import "TGStoryPostOptions.h"
#import "TGStoryComposer.h"
#import "TGStoryStatisticsViewController.h"
#import "TGStoriesViewControllerInternal.h"

@implementation TGStoriesViewController

- (void)dealloc {
	[self tearDownPaging];
}

@synthesize chatId = _chatId;

- (instancetype)initWithChatId:(int64_t)chatId
					  storyIds:(NSArray *)storyIds
					startIndex:(NSInteger)startIndex {
	self = [super init];
	if (self != nil) {
		_chatId = chatId;
		_storyIds = [storyIds isKindOfClass:[NSArray class]] ? [storyIds copy] : [NSArray array];
		_index = startIndex;
		if (_index < 0 || _index >= (NSInteger)_storyIds.count)
			_index = 0;
		_stories = [[NSMutableDictionary alloc] init];
		_seen = [[NSMutableSet alloc] init];
	}
	return self;
}

+ (void)pushMyStoriesFrom:(UIViewController *)controller {
	if (controller.navigationController == nil)
		return;
	UIViewController *list = [self myStoriesController];
	if (!list)
		return;
	[controller.navigationController pushViewController:list animated:YES];
}

+ (UIViewController *)myStoriesController {
	NSDictionary *me = [[TGClient shared] me];
	if (me == nil)
		return nil;
	TGStoryMenuViewController *menu = [[TGStoryMenuViewController alloc] init];
	menu.chatId = TGStoryChatId(me, @"id");
	menu.title = TGStr_Settings_MyStories();
	return menu;
}

+ (void)pushStoriesOfChat:(int64_t)chatId
					 name:(NSString *)name
					 from:(UIViewController *)controller {
	[TGStoryListViewController pushMode:TGStoryListProfile
								 chatId:chatId
								  title:name.length ? name : TGStr_PeerInfo_PaneStories()
								   from:controller];
}

+ (void)openStoriesForChat:(int64_t)chatId
					  name:(NSString *)name
					  from:(UIViewController *)controller {
	if (controller.navigationController == nil)
		return;
	UINavigationController *navigation = controller.navigationController;
	[TGStoryService activeStoriesForChat:chatId completion:^(NSDictionary *active, TDError *error) {
		NSArray *stories = [active objectForKey:@"stories"];
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_Stories_ListLoadFailed()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}
		if (stories.count == 0) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_Stories_StatusEmpty()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}

		NSInteger maxRead = TGStoryNumber(active, @"maxReadStoryId");
		NSMutableArray *ids = [[NSMutableArray alloc] init];
		NSInteger start = 0;
		for (NSDictionary *story in stories) {
			if (![story isKindOfClass:[NSDictionary class]])
				continue;
			NSInteger storyId = TGStoryNumber(story, @"id");
			if (storyId <= maxRead)
				start = (NSInteger)ids.count + 1;
			[ids addObject:[NSNumber numberWithInteger:storyId]];
		}
		if (start >= (NSInteger)ids.count)
			start = 0;

		TGStoriesViewController *viewer = [TGStoriesViewController alloc];
		viewer = [viewer initWithChatId:chatId storyIds:ids startIndex:start];
		viewer.posterName = name;
		[navigation pushViewController:viewer animated:YES];
	}];
}

- (NSString *)resolvedPosterName {
	if (self.posterName.length > 0)
		return self.posterName;
	for (TDChat *chat in [[TGClient shared] chats]) {
		if (chat.identifier == _chatId)
			return TGChatTitle(chat, [[TGClient shared] savedMessagesChatId]) ?: @"";
	}
	return TGStr_Message_Story();
}

- (BOOL)isOwnStory {
	NSDictionary *me = [[TGClient shared] me];
	if (me == nil)
		return NO;
	return TGStoryChatId(me, @"id") == _chatId;
}

- (NSDictionary *)currentStory {
	if (_index < 0 || _index >= (NSInteger)_storyIds.count)
		return nil;
	return [_stories objectForKey:[_storyIds objectAtIndex:(NSUInteger)_index]];
}

- (NSInteger)currentStoryId {
	if (_index < 0 || _index >= (NSInteger)_storyIds.count)
		return 0;
	return [[_storyIds objectAtIndex:(NSUInteger)_index] integerValue];
}

@end
