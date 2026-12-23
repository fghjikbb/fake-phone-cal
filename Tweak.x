#import <UIKit/UIKit.h>
#import <CallKit/CallKit.h>
#import <AVFoundation/AVFoundation.h>

@interface FakeCallKitManager : NSObject <CXProviderDelegate>
@property (nonatomic, strong) CXProvider *provider;
@property (nonatomic, strong) NSUUID *currentCallUUID;
+ (instancetype)sharedInstance;
- (void)triggerIncomingCallWithName:(NSString *)callerName;
- (void)endCurrentCall;
@end

@implementation FakeCallKitManager

+ (instancetype)sharedInstance {
    static FakeCallKitManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[FakeCallKitManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        CXProviderConfiguration *config = [[CXProviderConfiguration alloc] initWithLocalizedName:@"電話"];
        config.supportsVideo = NO;
        config.maximumCallsPerCallGroup = 1;
        config.maximumCallGroups = 1;
        config.supportedHandleTypes = [NSSet setWithObject:@(CXHandleTypeGeneric)];
        config.includesCallsInRecents = YES;

        self.provider = [[CXProvider alloc] initWithConfiguration:config];
        [self.provider setDelegate:self queue:dispatch_get_main_queue()];
    }
    return self;
}

- (void)triggerIncomingCallWithName:(NSString *)callerName {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.currentCallUUID != nil) return;

        self.currentCallUUID = [NSUUID UUID];
        CXCallUpdate *update = [[CXCallUpdate alloc] init];
        update.remoteHandle = [[CXHandle alloc] initWithType:CXHandleTypeGeneric value:callerName];
        update.localizedCallerName = callerName;
        update.hasVideo = NO;

        [self.provider reportNewIncomingCallWithUUID:self.currentCallUUID
                                              update:update
                                          completion:^(NSError * _Nullable error) {
            if (error) {
                NSLog(@"[FakeCallDemo] CallKit report error: %@", error);
                self.currentCallUUID = nil;
            }
        }];
    });
}

- (void)endCurrentCall {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.currentCallUUID) {
            [self.provider reportCallWithUUID:self.currentCallUUID
                                  endedAtDate:[NSDate date]
                                       reason:CXCallEndedReasonRemoteEnded];
            self.currentCallUUID = nil;
        }
    });
}

#pragma mark - CXProviderDelegate

- (void)providerDidReset:(CXProvider *)provider {
    self.currentCallUUID = nil;
}

- (void)provider:(CXProvider *)provider performAnswerCallAction:(CXAnswerCallAction *)action {
    [action fulfill];
}

- (void)provider:(CXProvider *)provider performEndCallAction:(CXEndCallAction *)action {
    self.currentCallUUID = nil;
    [action fulfill];
}

- (void)provider:(CXProvider *)provider performSetMutedCallAction:(CXSetMutedCallAction *)action {
    [action fulfill];
}

@end

#pragma mark - Volume Button 10x Trigger Hook

static NSInteger gVolUpCount = 0;
static NSInteger gVolDownCount = 0;
static NSTimeInterval gLastVolUpTime = 0;
static NSTimeInterval gLastVolDownTime = 0;
static const NSTimeInterval kTapIntervalLimit = 1.2;
static const NSInteger kRequiredTaps = 10;

%hook SBVolumeControl

- (void)increaseVolume {
    %orig;
    NSTimeInterval now = [[NSProcessInfo processInfo] systemUptime];
    gVolDownCount = 0;

    if (now - gLastVolUpTime <= kTapIntervalLimit) {
        gVolUpCount += 1;
    } else {
        gVolUpCount = 1;
    }
    gLastVolUpTime = now;

    if (gVolUpCount >= kRequiredTaps) {
        gVolUpCount = 0;
        [[FakeCallKitManager sharedInstance] triggerIncomingCallWithName:@"Donald Trump"];
    }
}

- (void)decreaseVolume {
    %orig;
    NSTimeInterval now = [[NSProcessInfo processInfo] systemUptime];
    gVolUpCount = 0;

    if (now - gLastVolDownTime <= kTapIntervalLimit) {
        gVolDownCount += 1;
    } else {
        gVolDownCount = 1;
    }
    gLastVolDownTime = now;

    if (gVolDownCount >= kRequiredTaps) {
        gVolDownCount = 0;
        [[FakeCallKitManager sharedInstance] triggerIncomingCallWithName:@"爸爸"];
    }
}

%end
