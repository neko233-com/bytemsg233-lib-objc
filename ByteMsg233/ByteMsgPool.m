#import "ByteMsgPool.h"

@interface ByteMsgPool ()
@property (nonatomic, copy) id (^factory)(void);
@property (nonatomic, strong) NSMutableArray *items;
@end

@implementation ByteMsgPool

- (instancetype)initWithFactory:(id (^)(void))factory {
    self = [super init];
    if (self) {
        _factory = [factory copy];
        _items = [NSMutableArray array];
    }
    return self;
}

- (id)acquire {
    if (self.items.count > 0) {
        return [self.items lastObject];
    }
    return self.factory();
}

- (void)release:(id)value {
    if ([value respondsToSelector:@selector(reset)]) {
        [value reset];
    }
    [self.items addObject:value];
}

@end
