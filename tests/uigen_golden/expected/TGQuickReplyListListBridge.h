#import <Foundation/Foundation.h>
#import "TGQuickReplyListBridge.h"

@class TDQuickReplyShortcut;

@protocol TGQuickReplyListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDQuickReplyShortcut *)model;
- (void)accessoryModel:(TDQuickReplyShortcut *)model atIndexPath:(NSIndexPath *)indexPath;
- (void)deleteShortcutAt:(NSInteger)value;
- (void)moveFrom:(NSInteger)from to:(NSInteger)to;

@end

@interface TGQuickReplyListListItem : NSObject <TGQuickReplyListItem>

@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDQuickReplyShortcut *model;

@end

@interface TGQuickReplyListListBridge : NSObject <TGQuickReplyListBridge>

@property (nonatomic, weak) id<TGQuickReplyListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
