#import <Foundation/Foundation.h>
#import "TYPickShelfBridge.h"

@interface TYShelfItem : NSObject <TYPickShelfItem>

@property (nonatomic, copy, readonly) NSString *shelfId;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) BOOL selected;

- (instancetype)initWithShelfId:(NSString *)shelfId title:(NSString *)title selected:(BOOL)selected;

@end

@interface TYPickShelfDelegate : NSObject <TYPickShelfBridge>

@property (nonatomic, copy) NSArray *shelves;
@property (nonatomic, assign) BOOL loadFails;

@end
