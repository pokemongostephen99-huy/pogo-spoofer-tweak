#import <CoreLocation/CoreLocation.h>
#import <Foundation/Foundation.h>

static NSString *const kCoordsURL = @"https://pogo-spoofer-repo.pages.dev/coords.json";
static CLLocationCoordinate2D savedCoordinate = { 40.7128, -74.0060 };
static BOOL prefsLoaded = NO;

static NSString *const kLocalPrefs = @"/var/jb/var/mobile/Library/Preferences/com.yourname.pogo-spoofer.plist";

static void loadLocalPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kLocalPrefs];
    if (prefs && prefs[@"latitude"] && prefs[@"longitude"]) {
        savedCoordinate.latitude  = [prefs[@"latitude"]  doubleValue];
        savedCoordinate.longitude = [prefs[@"longitude"] doubleValue];
    }
}

static void fetchRemoteCoords(void) {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSData *data = [NSData dataWithContentsOfURL:[NSURL URLWithString:kCoordsURL] options:0 error:nil];
        if (!data) return;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![json isKindOfClass:[NSDictionary class]]) return;
        double lat = [json[@"lat"] doubleValue];
        double lon = [json[@"lon"] doubleValue];
        @synchronized ([NSString stringWithFormat:@"coords"]) {
            savedCoordinate = CLLocationCoordinate2DMake(lat, lon);
        }
    });
}

%ctor {
    if (!prefsLoaded) {
        prefsLoaded = YES;
        loadLocalPrefs();
        fetchRemoteCoords();
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            while (YES) {
                sleep(30);
                fetchRemoteCoords();
            }
        });
    }
}

%hook CLLocation
- (CLLocationCoordinate2D)coordinate {
    CLLocationCoordinate2D c;
    @synchronized ([NSString stringWithFormat:@"coords"]) {
        c = savedCoordinate;
    }
    return c;
}
%end

%hook CLLocationManager
- (CLLocation *)location {
    CLLocation *loc = %orig;
    return [@[@"lat", savedCoordinate.latitude] isKindOfClass:[NSNumber class]] ? loc : nil; // Fallback
}
%end

