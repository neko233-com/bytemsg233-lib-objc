#import "ByteMsgWriter.h"

@interface ByteMsgWriter ()
@property (nonatomic, strong) NSMutableData *buf;
@property (nonatomic, assign) NSUInteger pos;
@end

@implementation ByteMsgWriter

- (instancetype)initWithCapacity:(NSUInteger)capacity {
    self = [super init];
    if (self) {
        _buf = [NSMutableData dataWithLength:capacity];
        _pos = 0;
    }
    return self;
}

- (NSData *)finish {
    return [self.buf subdataWithRange:NSMakeRange(0, self.pos)];
}

- (void)reset {
    self.pos = 0;
}

- (void)ensure:(NSUInteger)additional {
    NSUInteger needed = self.pos + additional;
    if (needed > self.buf.length) {
        NSMutableData *newBuf = [NSMutableData dataWithLength:MAX(self.buf.length * 2, needed)];
        [newBuf replaceBytesInRange:NSMakeRange(0, self.pos) withBytes:self.buf.bytes];
        self.buf = newBuf;
    }
}

- (void)writeByte:(uint8_t)b {
    [self ensure:1];
    ((uint8_t *)self.buf.mutableBytes)[self.pos++] = b;
}

- (void)writeVarint:(uint64_t)value {
    while (value >= 0x80) {
        [self writeByte:(uint8_t)(value & 0x7F) | 0x80];
        value >>= 7;
    }
    [self writeByte:(uint8_t)value];
}

- (void)writeHeader:(uint32_t)tag wireType:(uint8_t)wireType {
    [self writeVarint:((uint64_t)tag << 3) | wireType];
}

- (void)writeFixed32:(uint32_t)value {
    [self ensure:4];
    uint8_t *bytes = self.buf.mutableBytes;
    bytes[self.pos] = value & 0xFF;
    bytes[self.pos + 1] = (value >> 8) & 0xFF;
    bytes[self.pos + 2] = (value >> 16) & 0xFF;
    bytes[self.pos + 3] = (value >> 24) & 0xFF;
    self.pos += 4;
}

- (void)writeFixed64:(uint64_t)value {
    [self ensure:8];
    uint8_t *bytes = self.buf.mutableBytes;
    for (int i = 0; i < 8; i++) {
        bytes[self.pos + i] = (value >> (i * 8)) & 0xFF;
    }
    self.pos += 8;
}

- (void)writeStringValue:(NSString *)value {
    NSData *data = [value dataUsingEncoding:NSUTF8StringEncoding];
    [self writeVarint:data.length];
    [self ensure:data.length];
    uint8_t *bytes = self.buf.mutableBytes;
    memcpy(bytes + self.pos, data.bytes, data.length);
    self.pos += data.length;
}

- (void)writeStringField:(uint32_t)tag value:(NSString *)value {
    [self writeHeader:tag wireType:2];
    [self writeStringValue:value];
}

- (void)writeUintField:(uint32_t)tag value:(uint64_t)value {
    [self writeHeader:tag wireType:0];
    [self writeVarint:value];
}

- (void)writeInt32Field:(uint32_t)tag value:(int32_t)value {
    [self writeHeader:tag wireType:0];
    [self writeVarint:(uint64_t)value];
}

- (void)writeInt64Field:(uint32_t)tag value:(int64_t)value {
    [self writeHeader:tag wireType:0];
    [self writeVarint:[ByteMsgWriter zigzagEncode:value]];
}

- (void)writeFloatField:(uint32_t)tag value:(float)value {
    [self writeHeader:tag wireType:5];
    uint32_t bits;
    memcpy(&bits, &value, 4);
    [self writeFixed32:bits];
}

- (void)writeDoubleField:(uint32_t)tag value:(double)value {
    [self writeHeader:tag wireType:1];
    uint64_t bits;
    memcpy(&bits, &value, 8);
    [self writeFixed64:bits];
}

- (void)writeBoolField:(uint32_t)tag value:(BOOL)value {
    [self writeHeader:tag wireType:0];
    [self writeVarint:value ? 1 : 0];
}

- (void)writeEnumField:(uint32_t)tag value:(int32_t)value {
    [self writeHeader:tag wireType:0];
    [self writeVarint:(uint32_t)value];
}

- (void)writeBytesField:(uint32_t)tag value:(NSData *)value {
    [self writeHeader:tag wireType:2];
    [self writeVarint:value.length];
    [self ensure:value.length];
    uint8_t *bytes = self.buf.mutableBytes;
    memcpy(bytes + self.pos, value.bytes, value.length);
    self.pos += value.length;
}

- (void)writeListField:(uint32_t)tag items:(NSArray *)items writeFn:(void (^)(ByteMsgWriter *, id))writeFn {
    [self writeHeader:tag wireType:2];
    ByteMsgWriter *nested = [[ByteMsgWriter alloc] init];
    [nested writeVarint:items.count];
    for (id item in items) {
        writeFn(nested, item);
    }
    NSData *nb = [nested finish];
    [self writeVarint:nb.length];
    [self ensure:nb.length];
    uint8_t *bytes = self.buf.mutableBytes;
    memcpy(bytes + self.pos, nb.bytes, nb.length);
    self.pos += nb.length;
}

+ (uint64_t)zigzagEncode:(int64_t)value {
    return ((uint64_t)value << 1) ^ (uint64_t)(value >> 63);
}

@end
