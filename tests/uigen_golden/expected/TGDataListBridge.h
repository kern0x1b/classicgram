#import <Foundation/Foundation.h>
#import "TGDataBridge.h"

@class TGDataRowModel;

@protocol TGDataListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)setArchiveRowsModel:(TGDataRowModel *)model on:(BOOL)on;
- (void)setPrivacyRowsModel:(TGDataRowModel *)model on:(BOOL)on;
- (BOOL)dataSaver;
- (BOOL)topChatsLoaded;
- (void)clearDatabaseWithCompletion:(void (^)(BOOL success, NSString *message))completion;
- (void)deleteSyncedContactsWithCompletion:(void (^)(BOOL success))completion;
- (void)openAutoDownload;
- (void)openAutosave;
- (void)openCache;
- (void)openDataUsage;
- (void)openDevice;
- (void)openWebBrowser;
- (void)setDataSaver:(BOOL)value;

@end

@interface TGDataListItem : NSObject <TGDataItem>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isReset;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL isTopPeers;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGDataListBridge : NSObject <TGDataBridge>

@property (nonatomic, weak) id<TGDataListHandler> handler;
@property (nonatomic, copy) NSArray *archiveRowsModels;
@property (nonatomic, copy) NSArray *privacyRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
