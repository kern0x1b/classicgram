#import <Foundation/Foundation.h>
#import "TGChatLinkEditContent.h"

@protocol TGChatLinkEditBridge <NSObject>

- (TGChatLinkEditContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)linkName;
- (NSString *)nameMessage;
- (NSString *)nameDetail;
- (NSString *)bodyText;
- (BOOL)canSave;
- (void)bodyChanged:(NSString *)value;
- (void)save;
- (void)setLinkName:(NSString *)value completion:(void (^)(BOOL success))completion;

@end
