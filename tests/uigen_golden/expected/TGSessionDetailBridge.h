#import <Foundation/Foundation.h>
#import "TGSessionDetailContent.h"

@protocol TGSessionDetailItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSessionDetailBridge <NSObject>

- (TGSessionDetailContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
