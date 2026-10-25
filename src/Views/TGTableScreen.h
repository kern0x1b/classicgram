#import <Foundation/Foundation.h>
#import "TGTableSection.h"

@interface TGTableScreen : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *copiedText;
@property (nonatomic, strong, readonly) NSArray *sections;

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText;

- (void)addSection:(TGTableSection *)section;

@end
