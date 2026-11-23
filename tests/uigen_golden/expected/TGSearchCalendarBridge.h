#import <Foundation/Foundation.h>
#import "TGSearchCalendarContent.h"

@protocol TGSearchCalendarItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSearchCalendarBridge <NSObject>

- (TGSearchCalendarContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGSearchCalendarItem>)item;

@end
