#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface ByteMsgWriter : NSObject

- (instancetype)initWithCapacity:(NSUInteger)capacity;
- (NSData *)finish;
- (void)reset;

- (void)writeVarint:(uint64_t)value;
- (void)writeHeader:(uint32_t)tag wireType:(uint8_t)wireType;
- (void)writeFixed32:(uint32_t)value;
- (void)writeFixed64:(uint64_t)value;
- (void)writeStringValue:(NSString *)value;
- (void)writeStringField:(uint32_t)tag value:(NSString *)value;
- (void)writeUintField:(uint32_t)tag value:(uint64_t)value;
- (void)writeInt32Field:(uint32_t)tag value:(int32_t)value;
- (void)writeInt64Field:(uint32_t)tag value:(int64_t)value;
- (void)writeFloatField:(uint32_t)tag value:(float)value;
- (void)writeDoubleField:(uint32_t)tag value:(double)value;
- (void)writeBoolField:(uint32_t)tag value:(BOOL)value;
- (void)writeEnumField:(uint32_t)tag value:(int32_t)value;
- (void)writeBytesField:(uint32_t)tag value:(NSData *)value;
- (void)writeListField:(uint32_t)tag items:(NSArray *)items writeFn:(void (^)(ByteMsgWriter *writer, id item))writeFn;

+ (uint64_t)zigzagEncode:(int64_t)value;

@end

NS_ASSUME_NONNULL_END
