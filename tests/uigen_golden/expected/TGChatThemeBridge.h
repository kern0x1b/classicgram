#import <Foundation/Foundation.h>
#import "TGChatThemeContent.h"

@protocol TGChatThemeItem <NSObject>

@property (nonatomic, readonly, assign) BOOL isNamed;
@property (nonatomic, readonly, assign) BOOL isNone;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatThemeBridge <NSObject>

- (TGChatThemeContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGChatThemeItem>)item;

@end
