#import <Foundation/Foundation.h>
#import "TGUpgradedGiftInfoContent.h"

@protocol TGUpgradedGiftInfoItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isPlain;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGUpgradedGiftInfoBridge <NSObject>

- (TGUpgradedGiftInfoContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (void)selectItem:(id<TGUpgradedGiftInfoItem>)item;

@end
