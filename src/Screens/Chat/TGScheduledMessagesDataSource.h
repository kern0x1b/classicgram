#import <Foundation/Foundation.h>
#import "TGScheduledMessagesScreen.h"

@interface TGScheduledMessagesDataSource : NSObject <TGScheduledMessagesScreenSource>

@property (nonatomic, strong) NSArray *messages;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL remindersStyle;
@property (nonatomic, copy) NSString * (^previewOfMessage)(NSDictionary *message);
@property (nonatomic, copy) void (^onSelect)(NSDictionary *message);

+ (NSString *)identifierForMessage:(NSDictionary *)message;
- (NSString *)stampForMessage:(NSDictionary *)message;

@end
