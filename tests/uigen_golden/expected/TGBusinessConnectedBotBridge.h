#import <Foundation/Foundation.h>
#import "TGBusinessConnectedBotContent.h"

@protocol TGBusinessConnectedBotItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGBusinessConnectedBotBridge <NSObject>

- (TGBusinessConnectedBotContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)botDetail;
- (BOOL)canSave;
- (BOOL)hasBot;
- (void)askForBotUsername;
- (void)confirmDisconnect;
- (void)save;
- (void)toggleItem:(id<TGBusinessConnectedBotItem>)item on:(BOOL)on;

@end
