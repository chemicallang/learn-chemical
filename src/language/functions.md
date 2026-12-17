# Functions & Lambdas

Chemical supports top-level functions, methods, and powerful lambda expressions.

## Function Declarations

Functions are declared with the `func` keyword.

```ch
public func add(a : int, b : int) : int {
    return a + b
}
```

## Default Parameters

Functions can have default values for parameters. When a parameter has a default value, it becomes optional when calling the function.

```ch
func greet(name : std::string_view = "World") {
    println(`Hello, ${name}!`)
}

public func main() : int {
    greet()         // Prints: Hello, World!
    greet("Alice")  // Prints: Hello, Alice!
    return 0
}
```

### Default Parameters in Functions

```ch
func give_me_the_default_value(value : int = 832) : int {
    return value
}

public func main() : int {
    println(`${give_me_the_default_value()}`)     // 832
    println(`${give_me_the_default_value(100)}`)  // 100
    return 0
}
```

### Default Parameters in Struct Methods

Methods can also have default parameters:

```ch
struct Calculator {
    func add(&self, a : int, b : int = 10) : int {
        return a + b
    }
}

public func main() : int {
    var calc = Calculator {}
    println(`${calc.add(5)}`)      // 15 (5 + default 10)
    println(`${calc.add(5, 20)}`)  // 25 (5 + 20)
    return 0
}
```

> [!NOTE]
> Default parameters must be placed at the **end** of the parameter list. You cannot have a non-default parameter after a default one.

## Function Pointers

A basic function type refers to a pure function pointer. These **cannot capture** variables from their surrounding scope. A lambda must be created inside a function body.

```ch
func use_function_pointer() {
    var my_ptr : () => void = () => {
        println("I am a simple function pointer")
    }
    my_ptr()
}
```

Parameter names are required in a function type: write `(a : int) => int`, not `(int) => int`.

## Capturing with std::function

To capture variables from the environment (closures), you must use the `std::function` type. The capture list goes between `|` and `|` before the parameter list.

**Only `std::function` can hold capturing lambdas.**

```ch
func make_adder(base : int) : std::function<(n : int) => int> {
    // 'base' is captured by value
    return |base| (n : int) => {
        return base + n
    }
}

public func main() : int {
    var add_ten = make_adder(10)
    println(`${add_ten(5)}`)  // 15
    return 0
}
```

### Capture Types

#### Value Capture (`|val|`)

Copies the variable's value at the time of lambda creation:

```ch
func value_capture() : int {
    var temp = 11
    var fn : std::function<() => int> = |temp|() => {
        return temp  // Uses the copied value
    }
    return fn()
}
```

The copy is read-only inside the lambda: assigning to a value-captured variable is not supported.

#### Reference Capture (`|&var|`)

Captures a read-only reference to the original variable. Because the compiler cannot yet track the referent's lifetime through the capture, creating a reference capture requires an `unsafe` boundary:

```ch
func reference_capture() : int {
    var temp = 434
    var fn : std::function<() => int> = unsafe(|&temp|() => {
        return *temp  // Must dereference to access the value
    })
    return fn()
}
```

If you capture anything by reference and the original dies first, accessing it through the reference would be a memory error. Keep the original alive for as long as the closure is used.

#### Mutable Reference Capture (`|&mut var|`)

Captures a mutable reference, allowing modification:

```ch
func mutable_reference_capture() : int {
    var temp = 0
    var fn : std::function<() => int> = unsafe(|&mut temp|() => {
        *temp = 121  // Modifies the original variable
        return 0
    })
    fn()
    return temp  // 121
}
```

### Multiple Captures

Capture multiple variables in a single lambda:

```ch
func wrap_cap_lamb(ptr : *mut int, fn : std::function<() => int>) : std::function<() => void> {
    return |ptr, fn|() => {
        var result = fn()
        unsafe { *ptr = result }
    }
}
```

### Implicit Conversion

You can assign a capturing lambda directly to a `std::function`. The compiler wraps the lambda into a capturing object automatically.

```ch
func implicit_conversion() : int {
    var factor = 2
    var multiplier : std::function<(n : int) => int> = |factor| (n : int) => {
        return n * factor
    }
    return multiplier(21)
}
```

> [!IMPORTANT]
> If you attempt to capture variables `|x|` in a lambda assigned to a raw function pointer `(a : int) => int`, the compiler will issue an error.

## Capturing Lambdas with Parameters

Capturing lambdas can take parameters just like regular functions:

```ch
func take_cap_func(fun : std::function<(a : int) => int>) : int {
    return fun(256)
}

public func main() : int {
    // No capture
    const arg = take_cap_func(||(a : int) => {
        return a * 2
    })

    // With capture
    var x = 100
    const arg2 = take_cap_func(|x|(a : int) => {
        return a + x
    })
    return 0
}
```

### Automatic Dereference in Indexing

When a captured reference is used in an index operation, it is automatically dereferenced. The call still needs the `unsafe` boundary of the reference capture:

```ch
func take_cap_func(fun : std::function<(a : int) => int>) : int {
    return fun(256)
}

public func main() : int {
    var index = 0
    const arg = unsafe(take_cap_func(|&mut index|(a : int) => {
        var arr = [ 8323, 23485 ]
        return arr[index]  // index is automatically dereferenced
    }))
    return 0
}
```

## Capturing Structs

### By Reference

Capture a struct by reference to call methods on it:

```ch
func take_cap_func(fun : std::function<() => int>) : int {
    return fun()
}

struct MyStruct {
    var value : int
    func double(&self) : int { return value * 2 }
}

public func main() : int {
    var s = MyStruct { value : 92 }
    var result = unsafe(take_cap_func(|&mut s|() => {
        return s.double()  // Methods work on captured structs
    }))
    return 0
}
```

### By Pointer

Capture a struct pointer to access methods:

```ch
func take_cap_func(fun : std::function<() => int>) : int {
    return fun()
}

struct MyStruct {
    var value : int
    func double(&self) : int { return value * 2 }
}

public func main() : int {
    var s = new MyStruct { value : 32 }
    var result = take_cap_func(|s|() => {
        return unsafe(s.double())
    })
    unsafe { delete s }
    return 0
}
```

### Nested Member Access

Access nested struct members through captured pointers:

```ch
func take_cap_func(fun : std::function<() => int>) : int {
    return fun()
}

struct MyStruct {
    var value : int
    func double(&self) : int { return value * 2 }
}

struct Container {
    var value : MyStruct
}

public func main() : int {
    var container = new Container { value : MyStruct { value : 33 } }
    var result = take_cap_func(|container|() => {
        return unsafe(container.value.double())
    })
    unsafe { delete container }
    return 0
}
```

## Passing Functions

When designing APIs, use `std::function` if you want to allow users to pass closures. Use raw function pointers only if you want to enforce zero-allocation, non-capturing callbacks (similar to C).

```ch
func do_something(callback : std::function<() => void>) {
    callback()
}
```

## Extension Functions

Extension functions add new functionality to existing structs, variants, interfaces, or unions without modifying their original definition. They are defined by putting the receiver in parentheses before the function name.

**Extension functions can only be defined on references to structs, variants, unions, or interfaces. Non-generic extension functions on an interface require the interface to be marked `@static`.**

```ch
struct Point {
    var x : int
    var y : int
}

// Extension function for Point
func (p : &Point) distance_squared() : int {
    return p.x * p.x + p.y * p.y
}

public func main() : int {
    var pt = Point { x : 3, y : 4 }
    println(`${pt.distance_squared()}`)  // 25
    return 0
}
```

### Extension Functions on Inherited Structs

Extension functions defined on a base struct work on all derived structs:

```ch
struct BasePoint {
    var a : int
    var b : int
}

func (point : &BasePoint) sum() : int {
    return point.a + point.b
}

struct Vertex : BasePoint {
    var c : int
}

public func main() : int {
    var v = Vertex {
        BasePoint : BasePoint { a : 23, b : 8 },
        c : 2
    }
    println(`${v.sum()}`)  // 31
    return 0
}
```

### Generic Extension Functions on Structs

Extension functions can be generic:

```ch
struct MyStruct {
    var value : int

    func some_method(&self) : int {
        return value
    }
}

func <T> (thing : &mut MyStruct) ext_func_gen() : int {
    if(T is short) {
        return 2 + thing.some_method()
    } else if(T is int) {
        return 4 + thing.some_method()
    } else {
        return 8 + thing.some_method()
    }
}

public func main() : int {
    var s = MyStruct { value : 1 }
    println(`${s.ext_func_gen<short>()}`)  // 3
    println(`${s.ext_func_gen<int>()}`)    // 5
    println(`${s.ext_func_gen<long>()}`)   // 9
    return 0
}
```

### Generic Extension Functions on Interfaces

Extension functions are also useful for adding generic logic to interfaces:

```ch
interface Printable {
    func print(&self)
}

func <T : Printable> (item : &T) print_twice() {
    item.print()
    item.print()
}
```

Generic extension functions are called like methods: `value.print_twice()`.

Non-generic extension functions can only be added to interfaces marked `@static`:

```ch
@static
interface Summer {
    func sum(&self) : int
}

func (s : &Summer) triple_sum() : int {
    return s.sum() * 3
}
```

Without `@static`, the compiler rejects the extension function and asks you to make the interface static or move the function inside the interface.

### Extension Functions on Variants

Extension functions work on variants too:

```ch
variant Option<T> {
    Some(value : T)
    None()
}

func <T> (opt : &Option<T>) is_some() : bool {
    return opt is Option.Some
}
```

### Extension Functions on Unions

Extension functions can also be added to unions:

```ch
union Data {
    var int_val : int
    var float_val : float
}

func (d : &Data) is_int() : bool {
    return true  // simplified example
}
```
