#import "FCUUID/KeyChecker.h"

@interface KeyChecker ()

@property (nonatomic, strong) NSString *key;
@property (nonatomic, strong) NSString *uuid;
@property (nonatomic, strong) NSTimer *timer;

@end

@implementation KeyChecker

- (instancetype)initWithKey:(NSString *)key uuid:(NSString *)uuid {
    self = [super init];
    if (self) {
        _key = key;
        _uuid = uuid;
    }
    return self;
}

- (void)startCheckingWithCompletion:(void (^)(BOOL isValid))completion {
    [self checkKeyWithCompletion:completion];  // Сразу выполняем первую проверку
    self.timer = [NSTimer scheduledTimerWithTimeInterval:600.0
                                                  target:self
                                                selector:@selector(timerFired:)
                                                userInfo:[completion copy]
                                                 repeats:YES];  // Запускаем таймер на 10 минут
}

- (void)timerFired:(NSTimer *)timer {
    void (^completion)(BOOL) = timer.userInfo;
    [self checkKeyWithCompletion:completion];
}

- (void)checkKeyWithCompletion:(void (^)(BOOL isValid))completion {
    NSString *urlString = @"http://a0987693.xsph.ru/check_key.php";
    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];

    NSString *params = [NSString stringWithFormat:@"key=%@&uuid=%@&client_time=%@", self.key, self.uuid, [self currentTimeAsString]];
    NSData *postData = [params dataUsingEncoding:NSUTF8StringEncoding];
    NSString *postLength = [NSString stringWithFormat:@"%lu", (unsigned long)[postData length]];

    [request setHTTPMethod:@"POST"];
    [request setValue:postLength forHTTPHeaderField:@"Content-Length"];
    [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
    [request setHTTPBody:postData];

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            NSLog(@"Error checking key: %@", [error localizedDescription]);
            if (completion) completion(NO);
            return;
        }

        NSError *jsonError;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (jsonError) {
            NSLog(@"Error parsing JSON: %@", [jsonError localizedDescription]);
            if (completion) completion(NO);
            return;
        }

        NSNumber *result = json[@"result"];
        if ([result isEqualToNumber:@1]) {
            if (completion) completion(YES);
        } else {
            if (completion) completion(NO);
        }
    }];

    [task resume];
}

- (NSString *)currentTimeAsString {
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy-MM-dd HH:mm:ss"];
    return [dateFormatter stringFromDate:[NSDate date]];
}

@end