#import <Foundation/Foundation.h>
#import "TGBusinessMessageContent.h"

@protocol TGBusinessMessageItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, assign) BOOL isValue;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGBusinessMessageBridge <NSObject>

- (TGBusinessMessageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSInteger)kind;
- (BOOL)canSave;
- (BOOL)loaded;
- (BOOL)loadFailed;
- (NSString *)enabledFooter;
- (NSString *)messageHeader;
- (NSString *)scheduleHeader;
- (void)save;
- (void)selectItem:(id<TGBusinessMessageItem>)item;
- (void)toggleItem:(id<TGBusinessMessageItem>)item on:(BOOL)on;

@end
