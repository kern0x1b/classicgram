#import <Foundation/Foundation.h>
#import "TGSessionDetailBridge.h"

@class NSDictionary;

@protocol TGSessionDetailListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (BOOL)canAcceptCalls;
- (BOOL)canAcceptSecrets;
- (BOOL)isOtherDevice;
- (BOOL)isUnconfirmed;
- (NSString *)unconfirmedFooter;
- (void)confirmSession;
- (void)confirmTerminate;
- (void)setAcceptsCalls:(BOOL)value;
- (void)setAcceptsSecrets:(BOOL)value;

@end

@interface TGSessionDetailListItem : NSObject <TGSessionDetailItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGSessionDetailListBridge : NSObject <TGSessionDetailBridge>

@property (nonatomic, weak) id<TGSessionDetailListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
