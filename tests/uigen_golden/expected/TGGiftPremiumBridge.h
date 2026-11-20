#import <Foundation/Foundation.h>
#import "TGGiftPremiumContent.h"

@protocol TGGiftPremiumItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGGiftPremiumBridge <NSObject>

- (TGGiftPremiumContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canSend;
- (BOOL)hasOptions;
- (BOOL)isLoading;
- (NSString *)messageText;
- (NSString *)tierHeader;
- (void)send;
- (void)setMessageText:(NSString *)value;
- (void)selectItem:(id<TGGiftPremiumItem>)item;

@end
