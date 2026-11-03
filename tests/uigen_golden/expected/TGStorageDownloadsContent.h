#import <Foundation/Foundation.h>

@interface TGStorageDownloadsContent : NSObject

@property (nonatomic, assign) BOOL canPauseAll;
@property (nonatomic, copy) NSArray *clearRows;
@property (nonatomic, copy) NSString *downloadsHeader;
@property (nonatomic, copy) NSArray *entryRows;
@property (nonatomic, assign) BOOL hasEntries;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) NSString *pauseAllTitle;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, assign) BOOL showsLoadMore;

@end
