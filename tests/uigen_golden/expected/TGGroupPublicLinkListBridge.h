#import <Foundation/Foundation.h>
#import "TGGroupPublicLinkBridge.h"

@class TGPublicChatRowModel;

@protocol TGGroupPublicLinkListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGPublicChatRowModel *)model;
- (NSString *)linkName;
- (NSString *)statusText;
- (NSString *)prefixText;
- (NSString *)chatDetail;
- (BOOL)isAvailable;
- (BOOL)canSave;
- (BOOL)hasExistingUsername;
- (BOOL)hasPublicChats;
- (void)removePublicLink;
- (void)runCheck;
- (void)save;
- (void)setLinkName:(NSString *)value;

@end

@interface TGGroupPublicLinkListItem : NSObject <TGGroupPublicLinkItem>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGPublicChatRowModel *model;

@end

@interface TGGroupPublicLinkListBridge : NSObject <TGGroupPublicLinkBridge>

@property (nonatomic, weak) id<TGGroupPublicLinkListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
