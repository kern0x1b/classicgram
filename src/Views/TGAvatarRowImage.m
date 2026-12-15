#import "TGAvatarRowImage.h"
#import "TGContactRowMetrics.h"
#import "TGContactName.h"
#import "TGTableAvatarLoader.h"

@implementation TGAvatarRowImage {
	BOOL _chat;
	int64_t _identifier;
}

+ (instancetype)userAvatarWithUserId:(int64_t)userId {
	return [self sourceForChat:NO identifier:userId];
}

+ (instancetype)chatAvatarWithChatId:(int64_t)chatId {
	return [self sourceForChat:YES identifier:chatId];
}

+ (instancetype)sourceForChat:(BOOL)chat identifier:(int64_t)identifier {
	static NSMutableDictionary *sources = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		sources = [NSMutableDictionary dictionary];
	});
	NSString *key = [NSString stringWithFormat:@"%d.%lld", chat, identifier];
	TGAvatarRowImage *source = sources[key];
	if (!source) {
		source = [[self alloc] init];
		source->_chat = chat;
		source->_identifier = identifier;
		sources[key] = source;
	}
	return source;
}

- (UIImage *)rowImageForTitle:(NSString *)title {
	TGTableAvatarLoader *loader = [TGTableAvatarLoader shared];
	return _chat
		? [loader avatarForChatId:_identifier name:title]
		: [loader avatarForUserId:_identifier name:title];
}

- (CGFloat)rowImageHeight {
	return kContactRowHeight;
}

- (CGFloat)rowImageCornerRadius {
	return kContactAvatarCorner;
}

@end
