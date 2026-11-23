#import "TGStorageViewController.h"
#import "TGStorageKindName.h"

@class TDStorageStatisticsFast;
@class TDDownloadedFileCounts;

typedef enum {
	TGStorageActionKinds = 0,
	TGStorageActionEverything,
	TGStorageActionClearDrafts
} TGStorageAction;

@interface TGStorageViewController ()

@property (nonatomic, strong) TGStorageListBridge *list;
@property (nonatomic, assign) BOOL working;
@property (nonatomic, assign) BOOL clearingDraftsFlag;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL refreshing;
@property (nonatomic, assign) BOOL detailLoading;
@property (nonatomic, assign) BOOL detailLoaded;
@property (nonatomic, strong) TDStorageStatisticsFast *storage;
@property (nonatomic, strong) NSArray *typeEntries;
@property (nonatomic, assign) long long localThumbnailBytes;
@property (nonatomic, strong) NSArray *chatEntries;
@property (nonatomic, strong) NSArray *pendingFileTypes;
@property (nonatomic, assign) TGStorageAction pendingAction;
@property (nonatomic, strong) TDDownloadedFileCounts *downloadCounts;
@property (nonatomic, assign) BOOL downloadsFailed;
@property (nonatomic, assign) BOOL statisticsFailed;
@property (nonatomic, assign) BOOL detailFailed;
@property (nonatomic, assign) BOOL unavailableTitleLogged;

@end

@interface TGStorageViewController (Uigen)
- (void)appear;
@end
