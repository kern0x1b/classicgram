#import <Foundation/Foundation.h>
#import "tg_demo_index.h"
#import "tg_demo_typed.h"

@class TGDemoSession;

NSDictionary *TGDemoRespond(TGDemoSession *session, NSString *type, NSDictionary *request);
NSArray<NSString *> *TGDemoMockedFunctionNames(void);
NSArray<NSString *> *TGDemoFunctionNames(void);
NSString *TGDemoInitialAuthorizationStateName(void);

@interface TGDemoSession : NSObject
@property (nonatomic, readonly) TGDemoIndex *index;
@property (nonatomic, copy) NSString *authorizationState;
@property (nonatomic, readonly) NSMutableDictionary<NSString *, NSNumber *> *announced;
- (void)enqueue:(NSDictionary *)object;
- (void)enqueueAfterAnswer:(NSDictionary *)object;
- (void)handleRequest:(NSData *)json;
- (const char *)nextWithTimeout:(double)timeout;
@end
