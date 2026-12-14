#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SendLocation)
- (void)stopLiveLocationTrackingCleanup;
- (TGMessagePresentation *)trackedLiveLocationMessage;
- (BOOL)liveLocationTrackingHasExpired;
- (void)stopExpiredLiveLocationTracking;
- (BOOL)chatHasPendingLiveLocationCountdown;
- (void)refreshLiveLocationTimerState;
- (void)liveLocationRefreshTimerFired;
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
