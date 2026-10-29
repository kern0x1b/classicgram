#import "TGClient.h"

@interface TGClient (TGChatRowsHostDoubles)

- (NSString *)botServiceTextForMessage:(NSDictionary *)message;

@end

@implementation TGClient (TGChatRowsHostDoubles)

- (NSString *)botServiceTextForMessage:(NSDictionary *)message {
	return nil;
}

@end
