#import "TGLinkPreviewFactory.h"
#import "TDLib.h"

@implementation TGLinkPreviewFactory

+ (TDLinkPreviewOptions *)linkPreviewOptionsDisabled:(BOOL)disabled
												 url:(NSString *)url
									 forceSmallMedia:(BOOL)forceSmall
									 forceLargeMedia:(BOOL)forceLarge
									   showAboveText:(BOOL)showAboveText {
	return [[TDLinkPreviewOptions alloc] initWithIsDisabled:disabled
														url:url
											forceSmallMedia:forceSmall && !forceLarge
											forceLargeMedia:forceLarge
											  showAboveText:showAboveText];
}

@end
