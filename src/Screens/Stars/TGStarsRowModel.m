#import "TGStarsRowModel.h"

@interface TGStarsRowModel ()

@property (nonatomic, strong) TGStarsRowData *slot;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long height;
@property (nonatomic, assign) long long index;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL disabled;
@property (nonatomic, assign) BOOL disclosure;
@property (nonatomic, assign) BOOL destructive;

@end

@implementation TGStarsRowModel

+ (instancetype)modelWithSlot:(TGStarsRowData *)slot height:(NSInteger)height index:(NSInteger)index enabled:(BOOL)enabled {
	TGStarsRowModel *model = [[TGStarsRowModel alloc] init];
	model.slot = slot;
	model.height = height;
	model.index = index;
	model.enabled = enabled;
	model.disabled = !enabled;
	return model;
}

+ (instancetype)modelWithTitle:(NSString *)title index:(NSInteger)index destructive:(BOOL)destructive {
	TGStarsRowModel *model = [[TGStarsRowModel alloc] init];
	model.title = title;
	model.index = index;
	model.destructive = destructive;
	model.disclosure = !destructive;
	return model;
}

@end
