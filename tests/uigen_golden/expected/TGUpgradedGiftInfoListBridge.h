#import <Foundation/Foundation.h>
#import "TGUpgradedGiftInfoBridge.h"

@class NSArray;

@protocol TGUpgradedGiftInfoListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSArray *)model;
- (NSString *)screenTitle;

@end

@interface TGUpgradedGiftInfoListItem : NSObject <TGUpgradedGiftInfoItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isPlain;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSArray *model;

@end

@interface TGUpgradedGiftInfoListBridge : NSObject <TGUpgradedGiftInfoBridge>

@property (nonatomic, weak) id<TGUpgradedGiftInfoListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
