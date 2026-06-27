# bytemsg233-lib-objc

Objective-C runtime for `bytemsg233` generated code.

This repository provides encode/decode helpers, object pool, and enum utilities for generated Objective-C classes. Suitable for legacy iOS/macOS projects before Swift migration.

## Features

- `rent` / `return` pooling for zero-GC hot paths
- `NS_ENUM` support
- Varint, zigzag, string, bytes, list, map, nested message support
- Single-threaded by design: no locks, no dispatch queues, no background workers
- iOS 13+ / macOS 10.15+ compatible
- ARC-friendly, zero external dependencies

## Install

Copy-based install from the main repository:

```bash
bytemsg233 install-lib objc --to ./Vendor/ByteMsg233
```

Or add as a git submodule:

```bash
git submodule add https://github.com/neko233-com/bytemsg233-lib-objc.git Vendor/ByteMsg233
```

## Quick Start

```objc
typedef NS_ENUM(int32_t, HeroState) {
    HeroStateIdle   = 0,
    HeroStateMoving = 1,
    HeroStateDead   = 2,
};

@interface Hero : NSObject
@property (nonatomic, assign) uint32_t heroId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) HeroState state;
@property (nonatomic, strong) NSMutableArray<NSString *> *tags;

+ (instancetype)rent;
- (void)return;
- (void)reset;
- (NSData *)encode;
+ (instancetype)decode:(NSData *)data;
@end

@implementation Hero {
    static ByteMsgPool *_pool;
}

+ (void)initialize {
    if (self == [Hero class]) {
        _pool = [[ByteMsgPool alloc] initWithFactory:^{ return [[Hero alloc] init]; }];
    }
}

+ (instancetype)rent { return [_pool acquire]; }
- (void)return { [self reset]; [_pool release:self]; }

- (void)reset {
    _heroId = 0;
    _name = @"";
    _state = HeroStateIdle;
    [_tags removeAllObjects];
}

- (NSData *)encode {
    ByteMsgWriter *w = [[ByteMsgWriter alloc] init];
    [w writeUintField:1 value:_heroId];
    [w writeStringField:2 value:_name];
    [w writeEnumField:3 value:_state];
    [w writeListField:4 items:_tags writeFn:^(ByteMsgWriter *writer, NSString *item) {
        [writer writeStringValue:item];
    }];
    return [w finish];
}

+ (instancetype)decode:(NSData *)data {
    Hero *hero = [self rent];
    ByteMsgReader *r = [[ByteMsgReader alloc] initWithData:data];
    while (![r eof]) {
        FieldHeader h = [r readFieldHeader];
        switch (h.tag) {
            case 1: hero.heroId = [r readVarintUint32]; break;
            case 2: hero.name = [r readString]; break;
            case 3: hero.state = (HeroState)[r readVarintInt32]; break;
            case 4: hero.tags = [[r readList:^id(ByteMsgReader *reader) {
                return [reader readString];
            }] mutableCopy]; break;
            default: [r skipField:h.wireType]; break;
        }
    }
    return hero;
}

@end
```

## API

- `ByteMsgWriter`: field header, scalar, string, bytes, list, map, nested message writing
- `ByteMsgReader`: field header, scalar reading, field skipping with bounded length checks
- `ByteMsgPool`: single-threaded object pool with `acquire` / `release`
- Enum helpers for `NS_ENUM` value restore and validation

## Development

```bash
xcodebuild test
```
