#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

typedef double CLLocationDegrees;

typedef struct {
	CLLocationDegrees latitude;
	CLLocationDegrees longitude;
} CLLocationCoordinate2D;

static inline CLLocationCoordinate2D CLLocationCoordinate2DMake(CLLocationDegrees latitude, CLLocationDegrees longitude) {
	CLLocationCoordinate2D coordinate = {latitude, longitude};
	return coordinate;
}

typedef struct {
	CLLocationDegrees latitudeDelta;
	CLLocationDegrees longitudeDelta;
} MKCoordinateSpan;

typedef struct {
	CLLocationCoordinate2D center;
	MKCoordinateSpan span;
} MKCoordinateRegion;

static inline MKCoordinateSpan MKCoordinateSpanMake(CLLocationDegrees latitudeDelta, CLLocationDegrees longitudeDelta) {
	MKCoordinateSpan span = {latitudeDelta, longitudeDelta};
	return span;
}

static inline MKCoordinateRegion MKCoordinateRegionMake(CLLocationCoordinate2D centerCoordinate, MKCoordinateSpan span) {
	MKCoordinateRegion region = {centerCoordinate, span};
	return region;
}

@interface MKPointAnnotation : NSObject

@property (nonatomic, assign) CLLocationCoordinate2D coordinate;

@end

@interface MKMapView : UIView

@property (nonatomic, readonly, copy) NSArray *annotations;

- (void)addAnnotation:(id)annotation;
- (void)removeAnnotations:(NSArray *)annotations;
- (void)setRegion:(MKCoordinateRegion)region animated:(BOOL)animated;

@end
