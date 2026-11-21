#import <Foundation/Foundation.h>
#import "TGChatBackgroundBridge.h"

@class NSDictionary;

@protocol TGChatBackgroundListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)backgroundsFailed;
- (BOOL)backgroundsPending;
- (BOOL)blurred;
- (void)resetBackground;
- (void)setBlurred:(BOOL)value;
- (void)setCustomBackground;

@end

@interface TGChatBackgroundListItem : NSObject <TGChatBackgroundItem>

@property (nonatomic, assign) BOOL checked;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) id image;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatBackgroundListBridge : NSObject <TGChatBackgroundBridge>

@property (nonatomic, weak) id<TGChatBackgroundListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
