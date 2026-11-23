#import <Foundation/Foundation.h>
#import "TGFolderListBridge.h"

@class NSDictionary;

@protocol TGFolderListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActionsModel:(NSDictionary *)model;
- (void)setActionsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectFoldersModel:(NSDictionary *)model;
- (void)removeFoldersModel:(NSDictionary *)model;
- (void)selectRecommendedModel:(NSDictionary *)model;
- (BOOL)hasRecommended;
- (NSString *)listFooter;
- (void)moveFrom:(NSInteger)from to:(NSInteger)to;

@end

@interface TGFolderListListItem : NSObject <TGFolderListItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isAll;
@property (nonatomic, assign) BOOL isFolder;
@property (nonatomic, assign) BOOL isNewFolder;
@property (nonatomic, assign) BOOL isTags;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGFolderListListBridge : NSObject <TGFolderListBridge>

@property (nonatomic, weak) id<TGFolderListListHandler> handler;
@property (nonatomic, copy) NSArray *actionsModels;
@property (nonatomic, copy) NSArray *foldersModels;
@property (nonatomic, copy) NSArray *recommendedModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
