#import "TGMediaViewItem.h"

@implementation TGMediaViewItem

- (instancetype)initWithMessage:(TDMessage *)message
					thumbFileId:(int32_t)thumbFileId
					 fullFileId:(int32_t)fullFileId
				  thumbUniqueId:(NSString *)thumbUniqueId
					   duration:(NSInteger)duration
						isVideo:(BOOL)isVideo
						caption:(NSString *)caption
						 author:(NSString *)author
						  burns:(BOOL)burns
				   destructTimer:(NSInteger)destructTimer
					 destructIn:(NSTimeInterval)destructIn {
	self = [super init];
	if (self) {
		_message = message;
		_thumbFileId = thumbFileId;
		_fullFileId = fullFileId;
		_thumbUniqueId = [thumbUniqueId copy] ?: @"";
		_duration = duration;
		_isVideo = isVideo;
		_caption = [caption copy] ?: @"";
		_author = [author copy] ?: @"";
		_burns = burns;
		_destructTimer = destructTimer;
		_destructIn = destructIn;
	}
	return self;
}

+ (instancetype)itemWithMessage:(TDMessage *)message
					thumbFileId:(int32_t)thumbFileId
					 fullFileId:(int32_t)fullFileId
				  thumbUniqueId:(NSString *)thumbUniqueId
					   duration:(NSInteger)duration
						isVideo:(BOOL)isVideo
						caption:(NSString *)caption
						 author:(NSString *)author
						  burns:(BOOL)burns
				   destructTimer:(NSInteger)destructTimer
					 destructIn:(NSTimeInterval)destructIn {
	return [[TGMediaViewItem alloc] initWithMessage:message
										thumbFileId:thumbFileId
										 fullFileId:fullFileId
									  thumbUniqueId:thumbUniqueId
										   duration:duration
											isVideo:isVideo
											caption:caption
											 author:author
											  burns:burns
									  destructTimer:destructTimer
										 destructIn:destructIn];
}

@end
