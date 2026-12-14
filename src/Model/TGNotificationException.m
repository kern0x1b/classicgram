#import "TGNotificationException.h"
#import "TGStrings.h"

@implementation TGNotificationException

- (instancetype)initWithChatId:(int64_t)chatId
						 title:(NSString *)title
						 muted:(BOOL)muted
				   showPreview:(BOOL)showPreview
				   customSound:(BOOL)customSound
					   isStory:(BOOL)isStory {
	self = [super init];
	if (self) {
		_chatId = chatId;
		_title = title.length > 0 ? title : TGStr_ChatList_UnnamedChat();
		_muted = muted;
		_showPreview = showPreview;
		_customSound = customSound;
		_isStory = isStory;
	}
	return self;
}

+ (instancetype)chatExceptionWithChatId:(int64_t)chatId
								  title:(NSString *)title
								  muted:(BOOL)muted
							showPreview:(BOOL)showPreview
							customSound:(BOOL)customSound {
	return [[TGNotificationException alloc] initWithChatId:chatId
													 title:title
													 muted:muted
											   showPreview:showPreview
											   customSound:customSound
												   isStory:NO];
}

+ (instancetype)storyExceptionWithChatId:(int64_t)chatId title:(NSString *)title {
	return [[TGNotificationException alloc] initWithChatId:chatId
													 title:title
													 muted:YES
											   showPreview:NO
											   customSound:NO
												   isStory:YES];
}

@end
