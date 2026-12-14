#import <Foundation/Foundation.h>

@class TDError;
@class TDLinkPreview;

@interface TGWebLinkService : NSObject

+ (void)publicLinkForUsername:(NSString *)username completion:(void (^)(NSString *_Nullable link, TDError *_Nullable error))completion;
+ (void)linkPreviewForText:(NSString *)text
					   url:(NSString *)url
		   forceSmallMedia:(BOOL)forceSmallMedia
		   forceLargeMedia:(BOOL)forceLargeMedia
			 showAboveText:(BOOL)showAboveText
				completion:(void (^)(TDLinkPreview *_Nullable preview, TDError *_Nullable error))completion;

@end

#import "TGWebLinkService+Facade.h"
