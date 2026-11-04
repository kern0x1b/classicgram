#import <Foundation/Foundation.h>

@class TDError;
@class TDMessage;

@interface TGMessageService : NSObject

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
	  clearDraft:(BOOL)clearDraft
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

@end

#import "TGMessageService+Facade.h"
