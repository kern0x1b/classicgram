#import <Foundation/Foundation.h>
#import "TGChatBackgroundContent.h"

@protocol TGChatBackgroundItem <NSObject>

@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGChatBackgroundBridge <NSObject>

- (TGChatBackgroundContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)backgroundsFailed;
- (BOOL)backgroundsPending;
- (BOOL)blurred;
- (void)resetBackground;
- (void)setBlurred:(BOOL)value;
- (void)setCustomBackground;
- (void)selectItem:(id<TGChatBackgroundItem>)item;

@end
