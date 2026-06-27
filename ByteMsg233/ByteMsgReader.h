#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct {
    uint32_t tag;
    uint8_t wireType;
} ByteMsgFieldHeader;

@interface ByteMsgReader : NSObject

- (instancetype)initWithData:(NSData *)data;
- (BOOL)eof;
- (ByteMsgFieldHeader)readFieldHeader;
- (uint64_t)readVarint;
- (uint32_t)readVarintUint32;
- (int32_t)readVarintInt32;
- (uint32_t)readFixed32;
- (uint64_t)readFixed64;
- (BOOL)readBool;
- (int32_t)readEnum;
- (NSString *)readString;
- (NSData *)readBytes;
- (void)skipField:(uint8_t)wireType;
- (NSArray *)readList:(id (^)(ByteMsgReader *reader))readFn;
- (NSArray *)readPackedVarints;

+ (int64_t)zigzagDecode:(uint64_t)value;

@end

NS_ASSUME_NONNULL_END
