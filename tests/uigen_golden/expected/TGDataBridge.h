#import <Foundation/Foundation.h>
#import "TGDataContent.h"

@protocol TGDataItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isReset;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, assign) BOOL isTopPeers;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGDataBridge <NSObject>

- (TGDataContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)toggleItem:(id<TGDataItem>)item on:(BOOL)on;

@end
