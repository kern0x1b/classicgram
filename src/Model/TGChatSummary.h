#import <Foundation/Foundation.h>

@class TDChat;
@class TDSupergroup;

NS_ASSUME_NONNULL_BEGIN

@interface TGChatSummary : NSObject

@property (nonatomic, readonly) int64_t chatId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly) BOOL isSaved;
@property (nonatomic, readonly, nullable) NSString *username;
@property (nonatomic, readonly, nullable) NSNumber *photoFileId;
@property (nonatomic, readonly, nullable) NSNumber *memberCount;
@property (nonatomic, readonly) BOOL isChannel;
@property (nonatomic, readonly) BOOL isGroup;
@property (nonatomic, readonly) BOOL isPrivate;
@property (nonatomic, readonly) BOOL isVerified;
@property (nonatomic, readonly) BOOL isScam;
@property (nonatomic, readonly) BOOL isFake;

+ (instancetype)summaryForChat:(TDChat *)chat
					supergroup:(nullable TDSupergroup *)supergroup
				   savedChatId:(int64_t)savedChatId
					savedTitle:(NSString *)savedTitle;

@end

NS_ASSUME_NONNULL_END
