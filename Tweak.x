#import <CoreLocation/CoreLocation.h>
#import <Foundation/Foundation.h>

static NSString *const kCoordsURL = @"https://pogo-spoofer-repo.pages.dev/coords.json";
static CLLocationCoordinate2D savedCoordinate = { 40.7128, -74.0060 }; // Default NYC
static BOOL prefsLoaded = NO;

static NSString *const kLocalPrefs = @"/var/jb/var/mobile/Library/Preferences/com.yourname.pogo-spoofer.plist";

static void loadLocalPrefs(void) {
    if (prefsLoaded) return;
    prefsLoaded = YES;
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kLocalPrefs];
    if (prefs && prefs[@"latitude"] && prefs[@"longitude"]) {
        savedCoordinate.latitude  = [prefs[@"latitude"]  doubleValue];
        savedCoordinate.longitude = [prefs[@"longitude"] doubleValue];
    }
}

static void fetchRemoteCoords(void) {
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSData *data = [[NSData alloc] initWithContentsOfURL:[NSURL URLWithString:kCoordsURL] error:nil];
        if (!data) return;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (json && [json isKindOfClass:[NSDictionary class]]) {
            @synchronized(&savedCoordinate) {
                savedCoordinate.latitude = [json[@"lat"] doubleValue];
                savedCoordinate.longitude = [json[@"lon"] doubleValue];
            }
        }
    });
}

%ctor {
    loadLocalPrefs();
    fetchRemoteCoords();
    // Update web coords every 30s
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        while (1) {
            sleep(30);
            fetchRemoteCoords();
        }
    });
}

%hook CLLocation
- (CLLocationCoordinate2D)coordinate {
    CLLocationCoordinate2D c;
    @synchronized(&savedCoordinate) { c = savedCoordinate; }
    return c;
}
%end

%hook CLLocationManager
- (CLLocation *)location {
    CLLocation *loc = %orig;
    // Force returned location to match spoof coords
    if (!loc) return nil;
    return [[CLLocation alloc] initWithLatitude:savedCoordinate.latitude
                                      longitude:savedCoordinate.longitude];
}
%end
