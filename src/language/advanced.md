# Advanced Features

Chemical includes powerful features for library authors and performance-critical applications. However, this stuff
is experimental.

## Operator Overloading

You can define how symbols like `+`, `-`, `*`, etc., work for your custom structs by implementing the interfaces in
the `core::ops` namespace. The module must have `core` in scope (for example `import core` in `chemical.mod`).

### Example: Vector Addition
```ch
struct Vec2 {
    var x : float
    var y : float
}

impl core::ops::Add<Vec2> for Vec2 {
    // Implement the Add interface
    func add(&self, rhs : Vec2) : Vec2 {
        return Vec2 { x : self.x + rhs.x, y : self.y + rhs.y }
    }
}

func demo() {
    var v1 = Vec2 { x : 1.0f, y : 2.0f }
    var v2 = Vec2 { x : 3.0f, y : 4.0f }
    var v3 = v1 + v2 // Automatically calls .add()!
}
```

Available interfaces include `Add`, `Sub`, `Mul`, `Div`, `PartialEq` (`==`), and more. Most take generic
parameters, so `Add<Vec2>` means "add another `Vec2` and produce a `Vec2`".

## Comptime (Compile-time Execution)

Chemical allows you to run code during compilation. This is perfect for generating data or choosing logic based on the target OS.

### Comptime If
```ch
comptime if (def.windows) {
    // This code only exists if compiling for Windows
} else {
    // This code only exists for other platforms
}
```

### Comptime Functions
Functions marked `comptime` can be executed by the compiler.

```ch
comptime func answer() : int {
    return 42
}

func demo() {
    var x = answer() // 42
}
```

A public comptime function may only call runtime functions that are marked `@retained`.

### Comptime Constructors

You can define constructors that run during compilation. These can return struct instances directly:

```ch
struct Pair {
    var a : int
    var b : int

    @make
    comptime func from_sum(sum : %literal<int>) {
        return Pair {
            a : sum / 2,
            b : sum / 2
        }
    }
}

func demo() {
    var p = Pair(10)
    // p.a is 5, p.b is 5
}
```

`@expand` marks a comptime function as a template. Instead of being evaluated once by the comptime engine,
its body is expanded (spliced) at each call site, which lets it forward runtime values such as
`%runtime<T>` into runtime code.

A comptime constructor can also delegate to a runtime constructor. Either the struct or the delegated
function must be `@retained` (a constructor function also qualifies):

```ch
@retained
struct Counter {
    var value : int

    @constructor
    @expand
    comptime func from_ptr(thing : %runtime<*mut int>) {
        return actual(thing, 1)
    }

    @constructor
    func actual(thing : *mut int, inc : int) {
        return { value : unsafe(*thing) + inc }
    }
}

func demo() {
    var n = 5
    var c = Counter(&raw mut n)
    // c.value is 6
}
```

### Comptime Types: `%literal` and `%runtime`

- `%literal<T>`: Represents a compile-time constant of type `T`.
- `%runtime<T>`: Represents a value that will only be available at runtime, but can be passed through comptime logic.

```ch
@retained
struct Logger {
    var value : int

    @constructor
    @expand
    comptime func logger(thing : %runtime<*mut int>) {
        // Delegate to an actual runtime constructor
        return actual(thing)
    }

    @constructor
    func actual(thing : *mut int) {
        return { value : unsafe(*thing) }
    }
}
```

## Intrinsics API

Chemical provides a set of low-level compiler intrinsics via the `intrinsics` namespace. These are mostly used inside `comptime` blocks.

| Intrinsic                           | Description                                                              |
|-------------------------------------|--------------------------------------------------------------------------|
| `intrinsics::size(str)`             | Returns the length of a string literal at compile-time.                  |
| `intrinsics::get_line_no()`         | Returns the current source line number.                                  |
| `intrinsics::get_caller_line_no()`  | Returns the line number of the caller.                                   |
| `intrinsics::get_module_name()`     | Returns the name of the current module.                                  |
| `intrinsics::get_module_scope()`    | Returns the current module's scope path.                                 |
| `intrinsics::get_target()`          | Returns information about the compilation target.                        |
| `intrinsics::get_child_fn<T>(name)` | Retrieves a function pointer for a member function by its name (string). |

### Example: Reflection-like Function Access

```ch
struct MyAPI {
    func execute() { println("Executed!") }
}

comptime func get_exec_fn() : () => void {
    return intrinsics::get_child_fn<MyAPI>("execute") as () => void
}

func demo() {
    var fn = get_exec_fn()
    fn() // Calls MyAPI.execute
}
```

## Attributes (Annotations)

Attributes provide metadata to the compiler.

- `@extern`: Marks a function defined in another language (usually C).
- `@test`: Marks a function for the test runner.
- `@deprecated`: Issues a warning when the function is used.
- `@inline`: Hints that the compiler should inline this function.
- `@no_mangle`: Tells the compiler to keep the function name exactly as written in the resulting C/binary code.

```ch
@deprecated("Use new_system instead")
func old_system() {
    println("old")
}
```
