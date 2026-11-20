#import <Foundation/Foundation.h>
#import "TGFolderListContent.h"

@protocol TGFolderListItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isAll;
@property (nonatomic, readonly, assign) BOOL isFolder;
@property (nonatomic, readonly, assign) BOOL isNewFolder;
@property (nonatomic, readonly, assign) BOOL isTags;
@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGFolderListBridge <NSObject>

- (TGFolderListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)hasRecommended;
- (NSString *)listFooter;
- (void)moveFrom:(NSInteger)from to:(NSInteger)to;
- (void)selectItem:(id<TGFolderListItem>)item;
- (void)toggleItem:(id<TGFolderListItem>)item on:(BOOL)on;
- (void)removeItem:(id<TGFolderListItem>)item;

@end
