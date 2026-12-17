# Basic Syntax

Chemical syntax is designed to be familiar if you have used C, C++, or Rust, but with significant cleanups to make it more expressive.

## Variables and Constants

Chemical distinguishes between mutable variables, immutable constants, and compile-time values.

### Mutability
- `var`: Declares a **mutable** variable (can be changed).
- `const`: Declares an **immutable** constant (cannot be changed).

```chemical
var age : int = 25
age = 26  // okay

const PI = 3.14159
// PI = 3.14  // Error!
```

### Type Inference
If you provide an initial value, Chemical can often infer the type for you.

```chemical
var name = "Alice"  // inferred as *char
var count = 10      // inferred as int
```

### Compile-time Variables
Use `comptime` to indicate that a value must be known at compile time. A `comptime const` declaration lives at module scope, but a `comptime { ... }` block can also appear inside a function:

```chemical
comptime const VERSION = "1.0.0"
```

## Data Types

### Primitive Types
- **Integers**: `i8`, `i16`, `i32`, `i64`, `int128` and their unsigned counterparts `u8`, `u16`, `u32`, `u64`, `uint128`.
- **C-Compatible**: `char`, `short`, `int`, `long`, `longlong` (and `uchar`, `ushort`, `uint`, `ulong`, `ulonglong`).
- **Other**: `bool`, `void`, and `any` (an opaque type used for C interop and variadic parameters).

> [!NOTE]
> `int128` and `uint128` are supported by the LLVM backend, but not by the C/TinyCC backend yet.

### Floating Point Numbers

Chemical supports several floating-point types:
- `float`: 32-bit floating point. Use the `f` suffix for literals: `3.14f`
- `double`: 64-bit floating point. This is the default for decimal literals: `3.14`
- `longdouble`, `float128`: Extended precision types for specialized use.

```chemical
var f1 : float = 3.14f      // 32-bit float
var f2 : double = 3.14159   // 64-bit double (default)
var f3 = 2.5                // inferred as double
```

Integers are implicitly converted when used in expressions with floats or doubles:

```chemical
var x : float = 10.5f
var y = x + 5     // 5 is converted to float, result is 15.5f
```

### Default Member Values

You can provide default values for struct and variant members directly in their definition. This is useful for providing sensible defaults and is automatically picked up by constructors.

```chemical
struct Player {
    var health : int = 100
    var score  : int = 0
    var name   : *char = "Unnamed"
}

var p = Player {}
// p.health is 100
// p.score is 0
// p.name is "Unnamed"
```

Default values are also supported in variants, which is particularly useful when variants inherit from structs to share common state:

```chemical
struct Base {
    var id : int = -1
}

variant Entity : Base {
    Active(name : *char)
    Inactive()
}

var e = Entity.Active("Alice")
// e.id is -1
```

## Operators

### Pointers and References
In Chemical, a raw pointer is taken via `&raw thing` and a reference via `&thing`:

```chemical
var i = 0

// taking pointers
var j = &raw i             // a pointer to int (*int)
var j2 = &raw mut i        // a mutable pointer to int (*mut int)

// taking references
var r = &i                 // a reference to int (&int)
var r2 = &mut i            // a mutable reference to int (&mut int)
```

Assigning through a pointer or reference requires a dereference (and raw-pointer access requires an `unsafe` boundary).

### Increment and Decrement
Chemical supports the C-style increment and decrement operators (`++` and `--`).
- **Prefix**: `++i`, `--i` (increments/decrements then returns the new value).
- **Postfix**: `i++`, `i--` (returns the current value then increments/decrements).

```chemical
var i = 1
i++         // i is now 2
var j = ++i // i is 3, j is 3
var k = i-- // k is 3, i is now 2
```

Pointer arithmetic works too, but requires an unsafe boundary:

```chemical
var arr = [10, 20, 30]
var ptr = &raw arr[0]
unsafe { ptr++ }   // ptr now points to arr[1]
```

### Collections
- **Arrays**: Fixed size. `var arr : [5]int`
- **Slices**: A view over a run of elements, with a runtime length. `var list : [int]`

```chemical
var arr : [3]int = [10, 20, 30]
var list : [int] = arr   // slice over the array
```

## Control Flow

### If Statements
If statements can be used as traditional blocks or as expressions.

```chemical
var age = 20

if (age >= 18) {
    println("Adult")
} else {
    println("Minor")
}

// As an expression (no braces around the values)
var status = if (age >= 18) "Adult" else "Minor"
```

### Loops

Chemical provides several ways to repeat code:

- **For loop**: Standard `for(init; cond; step)`.
- **For-in loop**: Iterate over a collection.
- **While loop**: `while(cond)`.
- **Do-While loop**: `do { ... } while(cond)`.
- **Infinite loop**: Use `loop { ... }` for a loop that runs forever unless a `break` or `return` is encountered.

```chemical
// Standard for loop
for (var i = 0; i < 10; i++) {
    println(`${i}`)
}

// For-in loop
var arr = [10, 20, 30]
for (var x in arr) { println(`${x}`) }           // forward iteration
for (var x in arr reversed) { println(`${x}`) }  // reverse iteration
for (var x, i in arr) { println(`${i}: ${x}`) }  // with index

// While loop
var n = 0
while (n < 3) {
    n++
}

// Do-while loop
do {
    n--
} while (n > 0)

// Infinite loop
loop {
    if (n == 0) { break }
    n--
}
```

For-in works on arrays and on any type that implements `core::iterable::Iterable` (and `ReversibleIterable` for `reversed`).

### Switch
Switch statements are powerful and do not require `break` (no fallthrough by default).

```chemical
switch (day) {
    1 => println("Monday")
    2 => println("Tuesday")
    default => println("Other day")
}

// As an expression
var dayName = switch (day) {
    1 => "Monday"
    default => "Unknown"
}
```

Use braces when a case needs several statements:

```chemical
var multiplier : int
switch (mode) {
    1 => {
        println("Fast mode")
        multiplier = 10
    }
    default => {
        multiplier = 5
    }
}
```

## Control Flow as Values

In Chemical, `if`, `switch`, and even `loop` can be used as **expressions** that return a value. This is one of the most powerful features of the language.

### If as a Value

The simplest form returns a value from each branch:

```chemical
var status = if (age >= 18) "Adult" else "Minor"
```

A branch can also be a block that performs some work. The block's last item must be a value node: an `if`, `switch`, or `loop` value, or a parenthesized expression.

```chemical
var score = 95
var grade = if (score > 90) {
    var bonus = 5
    if (bonus > 0) score + bonus else score
} else 0
// grade is 100

var x = 5
var doubled = if (x > 0) { (x * 2) } else 0
// doubled is 10
```

> [!NOTE]
> This is a current compiler limitation: a bare expression as the block's last item is not accepted yet. Write `{ (x * 2) }` rather than `{ x * 2 }`; the unparenthesized form does not parse.

### Nested If Values

If expressions can be nested for complex logic:

```chemical
var i = 2
var j = if(i > 0) if(i < 2) 10 else 20 else 30
// When i=2: i>0 is true, i<2 is false, so j=20
// When i=1: i>0 is true, i<2 is true, so j=10
// When i=0: i>0 is false, so j=30
```

### Switch as a Value

Switch expressions directly return the value after `=>`:

```chemical
var dayName = switch (day) {
    1 => "Monday"
    2 => "Tuesday"
    3 => "Wednesday"
    default => "Unknown"
}
```

### Nested If in Switch

You can nest if expressions inside switch cases:

```chemical
var i = 2
var use_tens = true
var j = switch(i) {
    1 => if(use_tens) 10 else 100
    2 => if(use_tens) 20 else 200
    default => 0
}
// Result: 20
```

### Nested Switch in If

Similarly, switch expressions can be nested inside if:

```chemical
var i = 2
var j = if(i > 0) switch(i) {
    1 => 10
    2 => 20
    default => 40
} else 0
// Result: 20
```

### Loop as a Value

Use `break value` to return a value from a loop:

```chemical
var i = 0
var result = loop {
    if (i == 5) { break i }    // Returns 5
    i++
}
// result is 5
```

This is particularly useful for search patterns:

```chemical
var found_index = loop {
    if (current >= array_size) break -1
    if (array[current] == target) break current
    current++
}
```

### Struct Values in Control Flow

Control flow expressions work with struct types too:

```chemical
struct Container { var data : int }

var first = Container { data : 10 }
var second = Container { data : 20 }
var condition = true

var selected = if(condition) first else second
// selected.data is 10
```

## The in Expression

The `in` expression provides a concise way to check if a value matches one of several values. It works like a simplified switch expression that returns a boolean.

### Basic Usage

```chemical
// Check if a character is a vowel
var c = 'e'
var is_vowel = c in 'a', 'e', 'i', 'o', 'u'

// Store the result in a const
const x = 'a'
const result = x in 'a', 'b', 'c'  // true
```

### Negation with !in

Use `!in` to check if a value does NOT match any of the options:

```chemical
if (x !in 1, 2, 3) {
    // x is not 1, 2, or 3
    println("x is something else")
}
```

### In Control Flow

The `in` expression integrates naturally with if statements:

```chemical
var c = 'e'
if (c in 'a', 'e', 'i', 'o', 'u') {
    println("It's a vowel!")
}

var status_code = 404
if (status_code !in 200, 201, 204) {
    println("Request failed")
}
```

### Double Negation

For complex conditions:

```chemical
func is_abc(x : char) : bool {
    // This is true when x IS in the list
    return !(x !in 'a', 'b', 'c')
}
```

> [!NOTE]
> `in` is a boolean convenience: `x in a, b, c` is equivalent to `x == a || x == b || x == c`.
