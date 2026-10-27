#import "TGTableLocationMapCell.h"

#import <MapKit/MapKit.h>
#import "TGTableLocationMapData.h"
#import "TGTheme.h"

static const CGFloat kTGTableLocationMapInset = 15;

@interface TGTableLocationMapCell ()

@property (nonatomic, strong) MKMapView *map;

@end

@implementation TGTableLocationMapCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		_map = [[MKMapView alloc] init];
		_map.userInteractionEnabled = NO;
		_map.layer.cornerRadius = [[TGTheme shared] mediaCornerRadius];
		[self.contentView addSubview:_map];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	self.map.frame = CGRectInset(self.contentView.bounds, kTGTableLocationMapInset, 0);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableLocationMapData *location = (TGTableLocationMapData *)data;
	CLLocationCoordinate2D coordinate = CLLocationCoordinate2DMake(location.latitude, location.longitude);
	[self.map removeAnnotations:self.map.annotations];
	MKPointAnnotation *pin = [[MKPointAnnotation alloc] init];
	pin.coordinate = coordinate;
	[self.map addAnnotation:pin];
	[self.map setRegion:MKCoordinateRegionMake(coordinate, MKCoordinateSpanMake(0.01, 0.01)) animated:NO];
}

@end
