#import <Foundation/Foundation.h>
#import "TGAutoDownloadContent.h"

@protocol TGAutoDownloadItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *network;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGAutoDownloadBridge <NSObject>

- (TGAutoDownloadContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)useLessDataForCalls;
- (void)setUseLessDataForCalls:(BOOL)value;
- (void)selectItem:(id<TGAutoDownloadItem>)item;

@end
