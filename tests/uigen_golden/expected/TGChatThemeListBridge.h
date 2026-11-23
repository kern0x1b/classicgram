#import <Foundation/Foundation.h>
#import "TGChatThemeBridge.h"

@class NSDictionary;

@protocol TGChatThemeListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;

@end

@interface TGChatThemeListItem : NSObject <TGChatThemeItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL isNamed;
@property (nonatomic, assign) BOOL isNone;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatThemeListBridge : NSObject <TGChatThemeBridge>

@property (nonatomic, weak) id<TGChatThemeListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
