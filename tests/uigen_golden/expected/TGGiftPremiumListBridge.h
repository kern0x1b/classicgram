#import <Foundation/Foundation.h>
#import "TGGiftPremiumBridge.h"

@class NSDictionary;

@protocol TGGiftPremiumListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)tierHeader;
- (BOOL)isLoading;
- (BOOL)hasOptions;
- (BOOL)canSend;
- (NSString *)messageText;
- (void)send;

@end

@interface TGGiftPremiumListItem : NSObject <TGGiftPremiumItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isSelected;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGGiftPremiumListBridge : NSObject <TGGiftPremiumBridge>

@property (nonatomic, weak) id<TGGiftPremiumListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
