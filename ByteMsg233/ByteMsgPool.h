#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface ByteMsgPool : NSObject

- (instancetype)initWithFactory:(id (^)(void))factory;
- (id)acquire;
- (void)release:(id)value;

@end

NS_ASSUME_NONNULL_END
