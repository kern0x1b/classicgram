#import <Foundation/Foundation.h>

@class TDError;

@interface TGStorageService : NSObject

+ (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(TDError *error))completion;

@end

#import "TGStorageService+Facade.h"
