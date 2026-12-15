#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SendLocation)
- (BOOL)chatHasPendingLiveLocationCountdown;
- (void)refreshLiveLocationCountdownWatch;
- (void)liveLocationDidChange;
- (void)liveLocationShareFailedWithReason:(NSString *)reason;
- (void)sendCurrentLocation;
- (BOOL)startLocationUpdatesRequestingAuthorizationIfNeeded;
- (void)scheduleLocationFetchTimeout;
- (void)cancelLocationFetchTimeout;
- (void)locationFetchTimedOut;
- (void)prefetchVenueLocation;
- (void)sendVenueWithCachedLocation:(CLLocation *)fix;
- (void)locationManager:(CLLocationManager *)manager
	 didUpdateLocations:(NSArray *)locations;
- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error;
- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status;
- (void)chooseLiveLocationPeriodForLatitude:(double)latitude
								   longitude:(double)longitude
									 heading:(NSInteger)heading
									accuracy:(double)accuracy;
- (void)startLiveLocationWithLatitude:(double)latitude
							 longitude:(double)longitude
							   heading:(NSInteger)heading
							  accuracy:(double)accuracy
								period:(NSInteger)period;

@end
