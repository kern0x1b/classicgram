#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGChatRowFontRole) {
	TGChatRowFontRoleTitle = 0,
	TGChatRowFontRolePreview,
	TGChatRowFontRoleAuthor,
	TGChatRowFontRoleDraft,
	TGChatRowFontRoleCount
};

typedef id (^TGChatRowFontFactory)(TGChatRowFontRole role, double delta);

@interface TGChatRowFontCache : NSObject

- (instancetype)initWithFactory:(TGChatRowFontFactory)factory;
- (id)fontForRole:(TGChatRowFontRole)role delta:(double)delta;

@property (nonatomic, readonly) NSUInteger factoryCalls;

@end
