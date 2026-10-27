#import <Foundation/Foundation.h>
#import "TGStickersScreen.h"
#import "TGStickersViewController.h"

@interface TGStickersDataSource : NSObject <TGStickersScreenSource>

@property (nonatomic, weak) TGStickersViewController *controller;
@property (nonatomic, assign, readonly) TGStickersPage page;

- (instancetype)initWithPage:(TGStickersPage)page;

@end
