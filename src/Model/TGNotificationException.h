#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGNotificationException : NSObject

@property (nonatomic, readonly, assign) int64_t chatId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL muted;
@property (nonatomic, readonly, assign) BOOL showPreview;
@property (nonatomic, readonly, assign) BOOL customSound;
@property (nonatomic, readonly, assign) BOOL isStory;

+ (instancetype)chatExceptionWithChatId:(int64_t)chatId
								  title:(nullable NSString *)title
								  muted:(BOOL)muted
							showPreview:(BOOL)showPreview
							customSound:(BOOL)customSound;
+ (instancetype)storyExceptionWithChatId:(int64_t)chatId title:(nullable NSString *)title;

@end

NS_ASSUME_NONNULL_END
