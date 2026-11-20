#import <Foundation/Foundation.h>
#import "TGStarsDetailContent.h"

@protocol TGStarsDetailItem <NSObject>

@property (nonatomic, readonly, assign) BOOL accent;
@property (nonatomic, readonly, assign) BOOL destructive;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL muted;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStarsDetailBridge <NSObject>

- (TGStarsDetailContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)commentText;
- (NSString *)actionsCommentText;
- (BOOL)hasActions;
- (BOOL)actionsEnabled;
- (void)selectItem:(id<TGStarsDetailItem>)item;

@end
