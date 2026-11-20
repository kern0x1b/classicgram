#import <Foundation/Foundation.h>
#import "TGDirectMessagesBridge.h"

@class TDDirectMessagesChatTopic;

@protocol TGDirectMessagesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDDirectMessagesChatTopic *)model;
- (void)accessoryModel:(TDDirectMessagesChatTopic *)model atIndexPath:(NSIndexPath *)indexPath;
- (NSString *)screenTitle;

@end

@interface TGDirectMessagesListItem : NSObject <TGDirectMessagesItem>

@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDDirectMessagesChatTopic *model;

@end

@interface TGDirectMessagesListBridge : NSObject <TGDirectMessagesBridge>

@property (nonatomic, weak) id<TGDirectMessagesListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
