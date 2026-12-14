#import "TGStoryViewer.h"

@implementation TGStoryViewer

+ (instancetype)viewerWithIdentifier:(int64_t)identifier name:(NSString *)name emoji:(NSString *)emoji date:(int32_t)date {
	TGStoryViewer *viewer = [[TGStoryViewer alloc] init];
	viewer->_identifier = identifier;
	viewer->_name = name ?: @"";
	viewer->_emoji = emoji ?: @"";
	viewer->_date = date;
	return viewer;
}

@end
