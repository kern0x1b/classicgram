#import <Foundation/Foundation.h>
#import "TGStoryMenuContent.h"

@protocol TGStoryMenuItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStoryMenuBridge <NSObject>

- (TGStoryMenuContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (void)selectItem:(id<TGStoryMenuItem>)item;

@end
