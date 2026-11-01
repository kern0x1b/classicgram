#import <Foundation/Foundation.h>

@class TGDemoSession;
@class TGDemoStore;

typedef NSDictionary *(^TGDemoHandler)(TGDemoSession *session, NSDictionary *request);

static inline NSDictionary *TGDemoError(NSInteger code, NSString *message) {
	return @{@"@type": @"error", @"code": @(code), @"message": message};
}

static inline TGDemoHandler TGDemoNotMockedHandler(NSString *name) {
	return ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
		return TGDemoError(501, [NSString stringWithFormat:@"demo: %@ is not mocked", name]);
	};
}

NSDictionary<NSString *, TGDemoHandler> *TGDemoHandlers(void);

@interface TGDemoSession : NSObject
@property (nonatomic, readonly) TGDemoStore *store;
- (void)enqueue:(NSDictionary *)object;
- (void)enqueueAfterAnswer:(NSDictionary *)object;
- (void)handleRequest:(NSData *)json;
- (const char *)nextWithTimeout:(double)timeout;
@end
