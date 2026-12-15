#import <Foundation/Foundation.h>
#import "TGMediaItemRecord.h"

@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

@interface TGMediaListItem : NSObject <TGMediaItemRecord>

@property (nonatomic, readonly, strong) TDMessage *message;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *url;
@property (nonatomic, readonly, copy) NSString *mime;
@property (nonatomic, readonly, copy) NSString *fileType;
@property (nonatomic, readonly, assign) int64_t fileId;
@property (nonatomic, readonly, assign) NSInteger duration;
@property (nonatomic, readonly, assign) BOOL isVideoNote;

+ (instancetype)itemWithMessage:(TDMessage *)message
						  title:(nullable NSString *)title
						 detail:(nullable NSString *)detail
							url:(nullable NSString *)url
						   mime:(nullable NSString *)mime
					   fileType:(nullable NSString *)fileType
						 fileId:(int64_t)fileId
					   duration:(NSInteger)duration
					isVideoNote:(BOOL)isVideoNote;

@end

NS_ASSUME_NONNULL_END
