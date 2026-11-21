#import <Foundation/Foundation.h>

@class TGMessagePresentation;

@interface TGPublicPostRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, strong) TGMessagePresentation *presentation;

+ (instancetype)modelWithPresentation:(TGMessagePresentation *)presentation;

@end
