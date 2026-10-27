#import "TGTableScreenController.h"

@interface TGPhoneLabelViewController : TGTableScreenController

- (instancetype)initWithLabels:(NSArray *)labels
					  selected:(NSString *)selected
						onPick:(void (^)(NSString *label))onPick;

@end
