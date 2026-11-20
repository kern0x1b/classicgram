#import <Foundation/Foundation.h>
#import "TGAutoDownloadKindBridge.h"

@class NSDictionary;

@protocol TGAutoDownloadKindListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)setLoadingRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectMediaRowsModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (BOOL)autoDownloadEnabled;
- (void)choosePreset;
- (void)setAutoDownloadEnabled:(BOOL)value;

@end

@interface TGAutoDownloadKindListItem : NSObject <TGAutoDownloadKindItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGAutoDownloadKindListBridge : NSObject <TGAutoDownloadKindBridge>

@property (nonatomic, weak) id<TGAutoDownloadKindListHandler> handler;
@property (nonatomic, copy) NSArray *loadingRowsModels;
@property (nonatomic, copy) NSArray *mediaRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
