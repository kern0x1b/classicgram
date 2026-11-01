#import "TYPickShelfDelegate.h"
#import "TYPickShelfContent.h"

@implementation TYShelfItem

- (instancetype)initWithShelfId:(NSString *)shelfId title:(NSString *)title selected:(BOOL)selected {
    self = [super init];
    if (!self)
        return nil;
    _shelfId = [shelfId copy];
    _title = [title copy];
    _selected = selected;
    return self;
}

@end

@implementation TYPickShelfDelegate

- (TYPickShelfContent *)content {
    TYPickShelfContent *content = [TYPickShelfContent new];
    content.shelves = self.shelves;
    return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
    if (self.loadFails) {
        completion([NSError errorWithDomain:@"TYPickShelfDelegate" code:1 userInfo:nil]);
        return;
    }
    completion(nil);
}

@end
