#import <Foundation/Foundation.h>
#import "TGGiftValueInfoBridge.h"

@class NSArray;

@protocol TGGiftValueInfoListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSArray *)model;

@end

@interface TGGiftValueInfoListItem : NSObject <TGGiftValueInfoItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isFragment;
@property (nonatomic, assign) BOOL isPlain;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSArray *model;

@end

@interface TGGiftValueInfoListBridge : NSObject <TGGiftValueInfoBridge>

@property (nonatomic, weak) id<TGGiftValueInfoListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
