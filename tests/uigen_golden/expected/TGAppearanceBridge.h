#import <Foundation/Foundation.h>
#import "TGAppearanceContent.h"

@protocol TGAppearanceItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGAppearanceBridge <NSObject>

- (TGAppearanceContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGAppearanceItem>)item;
- (void)toggleItem:(id<TGAppearanceItem>)item on:(BOOL)on;

@end
