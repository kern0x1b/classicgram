#import <Foundation/Foundation.h>
#import "TGSavedMessagesTagsBridge.h"

@class TGSavedMessagesTagRow;

@protocol TGSavedMessagesTagsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGSavedMessagesTagRow *)model;
- (NSString *)screenTitle;
- (BOOL)isLoading;
- (void)reloadTags;

@end

@interface TGSavedMessagesTagsListItem : NSObject <TGSavedMessagesTagsItem>

@property (nonatomic, copy) NSString *badge;
@property (nonatomic, copy) NSString *glyph;
@property (nonatomic, strong) id glyphImage;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGSavedMessagesTagRow *model;

@end

@interface TGSavedMessagesTagsListBridge : NSObject <TGSavedMessagesTagsBridge>

@property (nonatomic, weak) id<TGSavedMessagesTagsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
