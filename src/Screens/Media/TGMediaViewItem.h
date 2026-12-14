#import <Foundation/Foundation.h>
#import "TGMediaItemRecord.h"

@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

@interface TGMediaViewItem : NSObject <TGMediaItemRecord>

@property (nonatomic, readonly, strong, nullable) TDMessage *message;
@property (nonatomic, readonly, assign) int32_t thumbFileId;
@property (nonatomic, readonly, assign) int32_t fullFileId;
@property (nonatomic, readonly, copy) NSString *thumbUniqueId;
@property (nonatomic, readonly, assign) NSInteger duration;
@property (nonatomic, readonly, assign) BOOL isVideo;
@property (nonatomic, readonly, copy) NSString *caption;
@property (nonatomic, readonly, copy) NSString *author;
@property (nonatomic, readonly, assign) BOOL burns;
@property (nonatomic, readonly, assign) NSInteger destructTimer;
@property (nonatomic, readonly, assign) NSTimeInterval destructIn;

+ (instancetype)itemWithMessage:(nullable TDMessage *)message
					thumbFileId:(int32_t)thumbFileId
					 fullFileId:(int32_t)fullFileId
				  thumbUniqueId:(nullable NSString *)thumbUniqueId
					   duration:(NSInteger)duration
						isVideo:(BOOL)isVideo
						caption:(nullable NSString *)caption
						 author:(nullable NSString *)author
						  burns:(BOOL)burns
				   destructTimer:(NSInteger)destructTimer
					 destructIn:(NSTimeInterval)destructIn;

@end

NS_ASSUME_NONNULL_END
