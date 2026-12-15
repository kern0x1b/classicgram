#import <Foundation/Foundation.h>

@class TDLinkPreviewOptions;

@interface TGLinkPreviewFactory : NSObject

+ (TDLinkPreviewOptions *)linkPreviewOptionsDisabled:(BOOL)disabled
											 url:(NSString *)url
										 forceSmallMedia:(BOOL)forceSmall
										 forceLargeMedia:(BOOL)forceLarge
										   showAboveText:(BOOL)showAboveText;

@end
