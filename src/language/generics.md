# Generics

Chemical provides a powerful generics system that allows you to write reusable, type-safe code. Generics can be applied to functions, structs, variants, and interfaces.

## Basic Syntax

Generic parameters are specified within angle brackets `< >` before the function name or after the type name.

```ch
struct Box<T> {
    var item : T
}

public func main() : int {
    var int_box = Box<int> { item : 42 }
    return 0
}
```

## Generic Functions

Generic functions can have multiple type parameters and work with any type:

```ch
func <T, K, R> sum(a : T, b : K) : R {
    return (a + b) as R
}

public func main() : int {
    // R only appears in the return type, so it must be given explicitly.
    var result = sum<int, int, int>(10, 20)

    // Explicit type parameters when needed
    var long_result = sum<long, long, long>(20, 30)
    return 0
}
```

## Generic Structs

Structs can have multiple generic type parameters:

```ch
struct PairGen<T, U, V> {
    var a : T
    var b : U

    func add(&self) : V {
        return (a + b) as V
    }
}

public func main() : int {
    var p = PairGen<int, int, int> { a : 10, b : 12 }
    var sum = p.add()
    return 0
}
```

### Generic Methods on Structs

Generic structs can contain methods, and methods themselves can introduce additional generic parameters:

```ch
struct GenericStruct<T, U> {
    var value1 : T
    var value2 : U

    func <V> generic_method(param : V) : V {
        return param
    }
}
```

> [!NOTE]
> A generic method declared on a generic struct can't be called yet: the compiler loses the struct's generic parameter. Until this is fixed, declare generic methods on non-generic structs.

## Default Type Parameters

You can provide default values for generic type parameters:

```ch
// R defaults to int if not specified
func <T, R = int> convert(value : T) : R {
    return value as R
}

// Struct with default type parameter
struct GenStructDef<T = long> {
    var value : T

    func test(&self) : bool {
        return T is long
    }
}

public func main() : int {
    // Using defaults (empty angle brackets)
    var s = GenStructDef<> { value : 10 }
    // Equivalent to GenStructDef<long> { value : 10 }
    return 0
}
```

When a function argument provides enough information, the inferred type takes precedence over the default:

```ch
func <T = short> give_me_size() : T {
    if(T is short) { return 2 } else if(T is int) { return 4 } else { return 8 }
}

public func main() : int {
    // If result is assigned to an int, T is inferred as int (not default short)
    var result : int = give_me_size()
    return 0
}
```

## Generic Dispatch and Constraints

You can constrain a generic type to only those that implement a specific interface. The constraint goes after the parameter (`<T : Printable>`) or in a `where` clause (`where T : Printable`).

```ch
interface Printable {
    func print(&self)
}

struct Item {
    var n : int
}

impl Printable for Item {
    func print(&self) { println(`item ${self.n}`) }
}

func <T : Printable> print_item(item : &T) {
    item.print()
}

public func main() : int {
    var it = Item { n : 5 }
    print_item(&it)
    return 0
}
```

## Conditional Compilation with is

The `if (T is Type)` construct allows the compiler to choose different code paths based on the concrete type provided for a generic parameter. This is similar to C++ `if constexpr`.

```ch
func <T> get_type_size() : int {
    if (T is short) {
        return 2
    } else if (T is int) {
        return 4
    } else if (T is long) {
        return 8
    } else {
        return sizeof(T) as int
    }
}
```

### Multi-Type Checks

You can combine multiple type checks:

```ch
func <T> gen_ret_func(value : T) : T {
    if(T is char || T is uchar || T is i8 || T is u8) {
        return value + 1
    } else if(T is short || T is ushort || T is i16 || T is u16) {
        return value + 2
    } else if(T is int || T is uint || T is i32 || T is u32) {
        return value + 4
    } else if(T is longlong || T is ulonglong || T is i64 || T is u64) {
        return value + 8
    } else {
        return value + 0
    }
}
```

### Inside Generic Structs

Type checks work inside generic struct methods:

```ch
struct TypeChecker<T> {
    func get_integer() : T {
        if(T is char || T is uchar) {
            return 1
        } else if(T is short || T is ushort) {
            return 2
        } else if(T is int || T is uint) {
            return 4
        } else if(T is bigint || T is ubigint) {
            return 8
        } else {
            return 0
        }
    }
}
```

## Generic Variants

Generics are essential for creating flexible data structures like `Option` or `Result`.

```ch
variant Option<T> {
    Some(value : T)
    None()
}

variant Result<T, E> {
    Ok(value : T)
    Err(error : E)
}

public func main() : int {
    var opt = Option.Some<int>(10)
    return 0
}
```

### Pattern Matching with Generic Variants

```ch
variant Option<T> {
    Some(value : T)
    None()
}

func get_value(opt : Option<int>) : int {
    switch(opt) {
        Some(value) => return value
        None => return -1
    }
}
```

## Generic Interfaces

Interfaces can be generic and use the `Self` keyword:

```ch
interface GenAddInterface<Output, Rhs = Self> {
    func add(&self, rhs : Rhs) : Output
}

struct Point {
    var a : int
    var b : int
}

impl GenAddInterface<Point, Point> for Point {
    func add(&self, rhs : Point) : Point {
        return Point {
            a : a + rhs.a,
            b : b + rhs.b
        }
    }
}
```

## Extension Functions on Generic Types

You can define extension functions for generic structs:

```ch
struct PairGen<T, U, V> {
    var a : T
    var b : U
}

func <T, U, V> (pair : &PairGen<T, U, V>) ext_div() : V {
    return (pair.a as V) / (pair.b as V)
}

public func main() : int {
    var p = PairGen<short, short, short> { a : 56, b : 7 }
    var result = p.ext_div<short, short, short>()  // 8
    return 0
}
```

## Generics in Namespaces

Generic types work within namespaces:

```ch
namespace gen_container {
    struct ContainedGen<T> {
        var x : T

        func size(&self) : int {
            if(T is short) { return 2 }
            else if(T is int) { return 4 }
            else if(T is bigint) { return 8 }
            else { return 0 }
        }
    }
}

public func main() : int {
    var x = gen_container::ContainedGen<int> { x : 10 }
    return 0
}
```

## Comptime Functions in Generic Contexts

Comptime functions called within generic contexts are re-evaluated for each type instantiation:

```ch
comptime func <T> comptime_func() : int {
    if(T is short) { return 2 }
    else if(T is int) { return 4 }
    else if(T is bigint) { return 8 }
    else { return 0 }
}

func <T> gen_wrap_comptime() : int {
    return comptime_func<T>()
}

public func main() : int {
    // Each call produces different results
    var a = gen_wrap_comptime<short>()   // 2
    var b = gen_wrap_comptime<int>()     // 4
    var c = gen_wrap_comptime<bigint>()  // 8
    return 0
}
```

## Lambda Functions in Generic Containers

Lambdas can exist inside generic functions and use the generic type:

```ch
func <T> gen_lamb_func() : T {
    var lamb : () => T = () => {
        return 287
    }
    return lamb()
}

func <T> gen_lamb_with_param() : T {
    var lamb : (a : T) => T = (a : T) => {
        return a
    }
    return lamb(93837)
}
```
