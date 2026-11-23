#import <Foundation/Foundation.h>
#import "TGGiftValueInfoContent.h"

@protocol TGGiftValueInfoItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isFragment;
@property (nonatomic, readonly, assign) BOOL isPlain;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGGiftValueInfoBridge <NSObject>

- (TGGiftValueInfoContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGGiftValueInfoItem>)item;

@end
