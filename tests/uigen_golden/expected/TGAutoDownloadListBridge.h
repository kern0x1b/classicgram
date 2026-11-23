#import <Foundation/Foundation.h>
#import "TGAutoDownloadBridge.h"

@class NSString;

@protocol TGAutoDownloadListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSString *)model;
- (BOOL)useLessDataForCalls;
- (void)setUseLessDataForCalls:(BOOL)value;

@end

@interface TGAutoDownloadListItem : NSObject <TGAutoDownloadItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *network;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSString *model;

@end

@interface TGAutoDownloadListBridge : NSObject <TGAutoDownloadBridge>

@property (nonatomic, weak) id<TGAutoDownloadListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
