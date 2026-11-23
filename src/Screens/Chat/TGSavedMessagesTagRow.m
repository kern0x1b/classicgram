#import "TGSavedMessagesTagRow.h"

@implementation TGSavedMessagesTagRow

+ (instancetype)rowWithKey:(NSString *)key label:(NSString *)label customEmojiId:(int64_t)customEmojiId count:(NSInteger)count {
	TGSavedMessagesTagRow *row = [[self alloc] init];
	row->_key = [key copy];
	row->_label = [label copy];
	row->_customEmojiId = customEmojiId;
	row->_count = count;
	return row;
}

@end
