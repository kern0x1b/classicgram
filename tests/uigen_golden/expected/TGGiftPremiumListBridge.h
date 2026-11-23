#import <Foundation/Foundation.h>
#import "TGGiftPremiumBridge.h"

@class TDPremiumGiftPaymentOption;

@protocol TGGiftPremiumListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDPremiumGiftPaymentOption *)model;
- (BOOL)isSelectedModel:(TDPremiumGiftPaymentOption *)model;
- (BOOL)canSend;
- (BOOL)hasOptions;
- (BOOL)isLoading;
- (NSString *)messageText;
- (NSString *)tierHeader;
- (void)send;
- (void)setMessageText:(NSString *)value;

@end

@interface TGGiftPremiumListItem : NSObject <TGGiftPremiumItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDPremiumGiftPaymentOption *model;

@end

@interface TGGiftPremiumListBridge : NSObject <TGGiftPremiumBridge>

@property (nonatomic, weak) id<TGGiftPremiumListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
