#import <Foundation/Foundation.h>
#import "TGStarsDetailBridge.h"

@class TGStarsDetailRowModel;

@protocol TGStarsDetailListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActionsModel:(TGStarsDetailRowModel *)model;
- (NSString *)screenTitle;
- (NSString *)commentText;
- (NSString *)actionsCommentText;
- (BOOL)hasActions;
- (BOOL)actionsEnabled;

@end

@interface TGStarsDetailListItem : NSObject <TGStarsDetailItem>

@property (nonatomic, assign) BOOL accent;
@property (nonatomic, assign) BOOL destructive;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL muted;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStarsDetailListBridge : NSObject <TGStarsDetailBridge>

@property (nonatomic, weak) id<TGStarsDetailListHandler> handler;
@property (nonatomic, copy) NSArray *actionsModels;
@property (nonatomic, copy) NSArray *detailsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
