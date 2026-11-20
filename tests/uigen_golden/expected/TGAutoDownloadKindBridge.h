#import <Foundation/Foundation.h>
#import "TGAutoDownloadKindContent.h"

@protocol TGAutoDownloadKindItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGAutoDownloadKindBridge <NSObject>

- (TGAutoDownloadKindContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)autoDownloadEnabled;
- (void)choosePreset;
- (void)setAutoDownloadEnabled:(BOOL)value;
- (void)selectItem:(id<TGAutoDownloadKindItem>)item;
- (void)toggleItem:(id<TGAutoDownloadKindItem>)item on:(BOOL)on;

@end
