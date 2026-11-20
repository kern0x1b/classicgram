#import <Foundation/Foundation.h>
#import "TGGiftPremiumContent.h"

@protocol TGGiftPremiumItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isSelected;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGGiftPremiumBridge <NSObject>

- (TGGiftPremiumContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)tierHeader;
- (BOOL)isLoading;
- (BOOL)hasOptions;
- (BOOL)canSend;
- (NSString *)messageText;
- (void)send;
- (void)selectItem:(id<TGGiftPremiumItem>)item;

@end
