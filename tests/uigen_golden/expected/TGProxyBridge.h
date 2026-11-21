#import <Foundation/Foundation.h>
#import "TGProxyContent.h"

@protocol TGProxyItem <NSObject>

@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isDirect;
@property (nonatomic, readonly, assign) BOOL isProxy;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGProxyBridge <NSObject>

- (TGProxyContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)hasPasteboardLink;
- (NSString *)proxiesFooter;
- (NSString *)statusDetail;
- (NSString *)statusText;
- (void)addTapped;
- (void)pasteTapped;
- (void)scanTapped;
- (void)selectItem:(id<TGProxyItem>)item;
- (void)longPressItem:(id<TGProxyItem>)item;
- (void)removeItem:(id<TGProxyItem>)item;

@end
