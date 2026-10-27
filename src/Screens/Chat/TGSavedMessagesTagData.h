#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGSavedMessagesTagData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *glyph;
@property (nonatomic, readonly, strong) UIImage *glyphImage;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *badge;

+ (instancetype)dataWithGlyph:(NSString *)glyph
				   glyphImage:(UIImage *)glyphImage
						title:(NSString *)title
					 subtitle:(NSString *)subtitle
						badge:(NSString *)badge;

@end
