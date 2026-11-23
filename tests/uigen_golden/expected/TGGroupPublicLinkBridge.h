#import <Foundation/Foundation.h>
#import "TGGroupPublicLinkContent.h"

@protocol TGGroupPublicLinkItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGGroupPublicLinkBridge <NSObject>

- (TGGroupPublicLinkContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)linkName;
- (NSString *)statusText;
- (NSString *)prefixText;
- (NSString *)chatDetail;
- (BOOL)isAvailable;
- (BOOL)canSave;
- (BOOL)hasExistingUsername;
- (BOOL)hasPublicChats;
- (void)removePublicLink;
- (void)runCheck;
- (void)save;
- (void)setLinkName:(NSString *)value;
- (void)selectItem:(id<TGGroupPublicLinkItem>)item;

@end
