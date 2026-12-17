# std: Core API Index

The `std` module provides the foundational building blocks of the Chemical language: containers, strings, formatting and error types. It is optimized for high performance and low memory overhead.

## Library Pages

- [Strings & Views](string.md)
- [concurrency: Multi-threading](concurrency.md)
- [fs: File System](fs.md)
- [json: Data Serialization](json.md)
- [net & http: Networking](net_http.md)
- [atomic: Low-level Operations](atomic.md)
- [interop: C & C++ Integration](interop.md)

## Containers

### `std::vector<T>`
A contiguous, dynamic array that grows as needed.

**Key methods:**
- `push(value)` / `push_back(value)`: Appends an element, growing the buffer if necessary.
- `pop() : Option<T>`: Removes and returns the last element. `pop_back()` removes it and discards it.
- `get(index) : Option<&T>`: The default, non-panicking accessor.
- `get_mut(index) : Option<&mut T>`: Mutable form of `get`.
- `get_ptr(index) : *mut T`: Raw pointer, for FFI boundaries.
- `at(index) : T`: Returns a copy; panics when out of bounds (`T` must be `Copy`).
- `at_ref(index) : &T` / `at_mut(index) : &mut T`: Panicking reference accessors.
- `reserve(capacity)`: Pre-allocates memory to avoid repeated reallocations.
- `erase(index)` / `remove(index)`: Removes an element and shifts the rest.
- `clear()`: Removes all elements and runs their destructors.
- `size()` / `capacity()` / `empty()`.

Use `get` in ordinary code, `at*` when the index is an invariant, and `get_ptr` only at a raw/FFI boundary.

### `std::unordered_map<K, V>`
A hash map with buckets and chained nodes. `K` must implement `Hashable` and `Eq`.

**Key methods:**
- `insert(key, value)`: Inserts a pair, or updates the value when the key already exists.
- `get(key : &K) : Option<&V>`: Safe lookup.
- `get_ptr(key : &K) : *mut V`: Raw lookup; `null` when the key is missing.
- `contains(key : &K)`: Returns `true` if the key exists.
- `erase(key : &K) : bool`: Removes the pair and returns whether it existed.
- `iterator()`: Manual traversal over key/value entries.
- `size()` / `empty()`.

`std::ordered_map<K, V>` has the same interface but preserves insertion order.

### `std::string` & `std::string_view`
- **`string`**: Owning, growable UTF-8 string with short string optimization (SSO).
- **`string_view`**: Non-owning reference to a character buffer.
- **`str`**: A borrowed view that is guaranteed to be valid UTF-8, made with `std::str.make_view` or `std::str.make_string`.

See [Strings & Views](string.md) for the full API.

## Specialized Strings

### `std::os_string`
Wraps platform-native strings (`char` on Linux, wide characters on Windows). Used when talking to the operating system, for example paths and environment variables.

### `std::u16_string`
A string of UTF-16 code units, for Windows APIs and some network protocols.

## Formatting and Streams

Chemical formats values through the `core::stream::Stream` interface: a type can be printed when it provides the stream write methods (or its own `stream` method). `std` ships `CommandLineStream` for the console and `StringStream` for building a `string`.

### Print Functions

`print`, `println`, `eprint` and `eprintln` write to standard output or standard error. They accept an *expressive string*: a plain literal or an interpolated string written in backticks.

```ch
import std

var x = 42
println(`The value is ${x}`)   // interpolation
println("A plain literal")     // no interpolation
```

Interpolation supports a format spec after a colon:

```ch
var n = 255
println(`hex=${n:x}`)   // hex=ff
```

Use `try_print`, `try_println`, `try_eprint` or `try_eprintln` when you need the I/O error instead of best-effort output.

You can format into a string directly:

```ch
var buf = std::string()
var sink = std::StringStream { str : &mut buf }
sink.writeSigned(-42 as bigint, 0u64)
println(`buf=${buf}`)
```

## Error Handling

### `std::Option<T>` & `std::Result<T, E>`

`Option<T>` is a variant with `Some(value)` and `None()`. `Result<T, E>` is a variant with `Ok(value)` and `Err(error)`. Both avoid nulls and exceptions.

```ch
func may_fail() : std::Result<int, int> {
    return std::Result.Ok<int, int>(10)
}

func find_value() : std::Option<int> {
    return std::Option.Some<int>(3)
}

public func main() {
    var result = may_fail()
    var Ok(value) = result else return
    println(`value=${value}`)

    var maybe = find_value()
    if(maybe.is_some()) {
        var Some(found) = maybe else return
        println(`found=${found}`)
    }
}
```

Useful methods: `is_some()` / `is_none()` on `Option`, `is_ok()` / `is_err()` on `Result`, and `Option.unwrap_or(default)`.

## System & Diagnostics

### `panic(message : *char)`
Aborts execution immediately; there is no unwinding. The call site's file, line and column are captured automatically and printed with the message.

```ch
func stop_here() {
    panic("Critical Failure!")
}
```

Because panics abort, use `Result` for recoverable errors. Bounds failures and allocation failure also abort. Signed integer overflow aborts only when you compile with `--overflow-checks` (off by default).

### Memory Management
- `malloc` / `realloc` / `free`: C-compatible heap allocation (requires `unsafe`).
- `dealloc`: The typed deallocation intrinsic used by library code.
