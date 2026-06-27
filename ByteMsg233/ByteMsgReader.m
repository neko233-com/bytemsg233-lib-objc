#import "ByteMsgReader.h"

@interface ByteMsgReader ()
@property (nonatomic, strong) NSData *data;
@property (nonatomic, assign) NSUInteger pos;
@end

@implementation ByteMsgReader

- (instancetype)initWithData:(NSData *)data {
    self = [super init];
    if (self) {
        _data = data;
        _pos = 0;
    }
    return self;
}

- (BOOL)eof {
    return self.pos >= self.data.length;
}

- (ByteMsgFieldHeader)readFieldHeader {
    uint64_t raw = [self readVarint];
    ByteMsgFieldHeader h;
    h.tag = (uint32_t)(raw >> 3);
    h.wireType = (uint8_t)(raw & 0x7);
    return h;
}

- (uint64_t)readVarint {
    uint64_t value = 0;
    uint shift = 0;
    const uint8_t *bytes = self.data.bytes;
    while (shift < 64) {
        if (self.pos >= self.data.length) return 0;
        uint8_t b = bytes[self.pos++];
        value |= (uint64_t)(b & 0x7F) << shift;
        if (b < 0x80) return value;
        shift += 7;
    }
    return value;
}

- (uint32_t)readVarintUint32 {
    return (uint32_t)[self readVarint];
}

- (int32_t)readVarintInt32 {
    return (int32_t)[self readVarint];
}

- (uint32_t)readFixed32 {
    if (self.data.length - self.pos < 4) return 0;
    const uint8_t *bytes = self.data.bytes;
    uint32_t v = bytes[self.pos] | (bytes[self.pos + 1] << 8) | (bytes[self.pos + 2] << 16) | (bytes[self.pos + 3] << 24);
    self.pos += 4;
    return v;
}

- (uint64_t)readFixed64 {
    if (self.data.length - self.pos < 8) return 0;
    const uint8_t *bytes = self.data.bytes;
    uint64_t v = 0;
    for (int i = 0; i < 8; i++) {
        v |= (uint64_t)bytes[self.pos + i] << (i * 8);
    }
    self.pos += 8;
    return v;
}

- (BOOL)readBool {
    return [self readVarint] != 0;
}

- (int32_t)readEnum {
    return (int32_t)[self readVarint];
}

- (NSString *)readString {
    uint64_t len = [self readVarint];
    if (len > self.data.length - self.pos) return @"";
    const uint8_t *bytes = self.data.bytes;
    NSString *s = [[NSString alloc] initWithBytes:bytes + self.pos length:(NSUInteger)len encoding:NSUTF8StringEncoding];
    self.pos += len;
    return s ?: @"";
}

- (NSData *)readBytes {
    uint64_t len = [self readVarint];
    if (len > self.data.length - self.pos) return [NSData data];
    NSData *d = [self.data subdataWithRange:NSMakeRange(self.pos, (NSUInteger)len)];
    self.pos += len;
    return d;
}

- (void)skipField:(uint8_t)wireType {
    switch (wireType) {
        case 0: [self readVarint]; break;
        case 1: self.pos += 8; break;
        case 2: { uint64_t n = [self readVarint]; self.pos += n; } break;
        case 5: self.pos += 4; break;
    }
}

- (NSArray *)readList:(id (^)(ByteMsgReader *))readFn {
    uint64_t count = [self readVarint];
    uint64_t len = [self readVarint];
    NSUInteger end = self.pos + len;
    NSMutableArray *items = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    for (uint64_t i = 0; i < count; i++) {
        [items addObject:readFn(self)];
    }
    self.pos = end;
    return items;
}

- (NSArray *)readPackedVarints {
    uint64_t count = [self readVarint];
    uint64_t len = [self readVarint];
    NSUInteger end = self.pos + len;
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    for (uint64_t i = 0; i < count; i++) {
        [arr addObject:@([self readVarint])];
    }
    self.pos = end;
    return arr;
}

+ (int64_t)zigzagDecode:(uint64_t)value {
    return (int64_t)((value >> 1) ^ -(value & 1));
}

@end
