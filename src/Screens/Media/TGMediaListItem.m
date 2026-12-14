#import "TGMediaListItem.h"

@implementation TGMediaListItem

- (instancetype)initWithMessage:(TDMessage *)message
						  title:(NSString *)title
						 detail:(NSString *)detail
							url:(NSString *)url
						   mime:(NSString *)mime
					   fileType:(NSString *)fileType
						 fileId:(int64_t)fileId
					   duration:(NSInteger)duration
					isVideoNote:(BOOL)isVideoNote {
	self = [super init];
	if (self) {
		_message = message;
		_title = [title copy] ?: @"";
		_detail = [detail copy] ?: @"";
		_url = [url copy] ?: @"";
		_mime = [mime copy] ?: @"";
		_fileType = [fileType copy] ?: @"";
		_fileId = fileId;
		_duration = duration;
		_isVideoNote = isVideoNote;
	}
	return self;
}

+ (instancetype)itemWithMessage:(TDMessage *)message
						  title:(NSString *)title
						 detail:(NSString *)detail
							url:(NSString *)url
						   mime:(NSString *)mime
					   fileType:(NSString *)fileType
						 fileId:(int64_t)fileId
					   duration:(NSInteger)duration
					isVideoNote:(BOOL)isVideoNote {
	return [[TGMediaListItem alloc] initWithMessage:message
											  title:title
											 detail:detail
												url:url
											   mime:mime
										   fileType:fileType
											 fileId:fileId
										   duration:duration
										isVideoNote:isVideoNote];
}

@end
