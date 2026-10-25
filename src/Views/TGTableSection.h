#import <Foundation/Foundation.h>
#import "TGTableRow.h"

@interface TGTableSection : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *header;
@property (nonatomic, copy, readonly) NSString *footer;
@property (nonatomic, strong, readonly) NSArray *rows;

+ (instancetype)sectionWithIdentifier:(NSString *)identifier
							   header:(NSString *)header
							   footer:(NSString *)footer;

- (void)addRow:(TGTableRow *)row;
- (void)addRows:(NSArray *)rows;

@end
