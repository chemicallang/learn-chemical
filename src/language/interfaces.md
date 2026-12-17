# Interfaces & Dynamic Dispatch

Interfaces define a set of methods that a type must implement. Chemical supports two forms of interface usage: **Static** and **Dynamic**.

## Interface Definition

Any struct or variant can implement an interface by defining the required methods.

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

// Implementing the interface
impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

public func main() : int {
    var r = Robot { id : 1 }
    r.say_hi()
    return 0
}
```

## Implementation Patterns

When you implement an interface using `impl`, or by adding it to the inheritance list, you must implement all its methods at once. Otherwise the compiler reports the missing methods.

### Using impl Blocks

The most common way to implement an interface:

```ch
interface Greeter {
    func hello(&self) : int
}

struct Widget {
    var id : int
}

impl Greeter for Widget {
    func hello(&self) : int {
        println(`Hello from Widget ${self.id}`)
        return self.id
    }
}
```

### Nested Implementation

You can also implement interfaces directly when defining a struct:

```ch
interface Speaker {
    func say_hi(&self)
}

struct Dog {
    var name : std::string_view

    impl Speaker for Dog {
        func say_hi(&self) {
            println(`Woof! I'm ${self.name}`)
        }
    }
}
```

### Generic Implementations

Generic impls are supported. Write the generic parameters after `impl`, and the concrete arguments on the interface and the type:

```ch
interface Animal<T> {
    func name(&self) : T
}

struct Dog<T> {
    var tag : T
}

impl <T> Animal<T> for Dog<T> {
    func name(&self) : T {
        return self.tag
    }
}

public func main() : int {
    var d = Dog<int> { tag : 7 }
    println(`${d.name()}`)
    return 0
}
```

The same implementation can be written inside the struct, where it shares the struct's generic parameter:

```ch
interface Animal<T> {
    func name(&self) : T
}

struct Dog<T> {
    var tag : T

    impl Animal<T> for Dog<T> {
        func name(&self) : T {
            return self.tag
        }
    }
}
```

The nested form is instantiated (monomorphized) together with the struct.

## Static Interfaces

Static interfaces are resolved at compile time. They behave like C function declarations.

Static interfaces can only be implemented once. The compiler throws an error if it finds multiple implementations for a static interface.

### When to Use Static Interfaces

- **Library Authors**: Declare expected functions that consumers must implement once.
- **C Interoperability**: Define callbacks or plugin interfaces
- **Zero Overhead**: When you need interface-like behavior without any runtime cost

```ch
@static
interface Adder {
    func add(&self, other : int) : int
}

struct Number {
    var value : int
}

impl Adder for Number {
    func add(&self, other : int) : int {
        return value + other
    }
}
```

### Static Interface Usage

Static interface methods are called directly without virtual dispatch:

```ch
@static
interface Adder {
    func add(&self, other : int) : int
}

struct Number {
    var value : int
}

impl Adder for Number {
    func add(&self, other : int) : int {
        return value + other
    }
}

func do_add(obj : &Adder, val : int) : int {
    return obj.add(val)  // Direct call, no vtable lookup
}
```

### Extension Functions on Static Interfaces

You can add extension functions to static interfaces, but not to normal interfaces:

```ch
@static
interface Summer {
    func sum(&self) : int
}

// Extension function accessible by any type implementing Summer
func (s : &Summer) triple_sum() : int {
    return s.sum() * 3
}
```

## Dynamic Dispatch

When you need to store different types that implement the same interface in a single list, or pass them around without knowing their exact type at compile time, use **Dynamic Dispatch**.

### Creating Dynamic Objects

Use the `dyn` keyword to create a **fat pointer**:

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

public func main() : int {
    var r = Robot { id : 1 }
    var s : dyn Speaker = dyn<Speaker>(r)

    s.say_hi()  // Dynamic dispatch via vtable
    return 0
}
```

### Fat Pointer Layout

A `dyn Interface` type is a fat pointer consisting of:

1. A pointer to the object instance
2. A pointer to the vtable (the interface implementation)

This is `16 bytes` on 64-bit systems (two pointers).

### Using Dynamic Objects in Functions

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

func make_speak(speaker : dyn Speaker) {
    speaker.say_hi()
}

public func main() : int {
    var robot = Robot { id : 42 }
    make_speak(dyn<Speaker>(robot))
    return 0
}
```

### Dynamic Objects as Return Values

A `dyn` value is a non-owning view. Returning one is allowed only when it points at storage that outlives the call, such as a caller-owned reference:

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

func as_speaker(r : &Robot) : dyn Speaker {
    return dyn<Speaker>(*r)
}

public func main() : int {
    var robot = Robot { id : 7 }
    var speaker = as_speaker(&robot)
    speaker.say_hi()
    return 0
}
```

Returning a `dyn` view of a temporary or local is rejected (see below).

### Dynamic Objects in Structs

Storing a `dyn` value is basically storing a reference. Be careful not to create a dangling reference.

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

struct SpeakerContainer {
    var speaker : dyn Speaker
}

public func main() : int {
    var robot = Robot { id : 10 }
    var container = SpeakerContainer { speaker : dyn<Speaker>(robot) }
    container.speaker.say_hi()
    return 0
}
```

### Safety and Lifetimes

> [!CAUTION]
> A `dyn` value does not own the object it points at. It is a two-word borrowed view: the object must stay alive for as long as the `dyn` value is used.

The compiler's borrow checker tracks `dyn` views. Two mistakes are rejected at compile time:

- Returning a `dyn` view of a local or temporary (`SAFE-LIFE-001`).
- Letting a `dyn` view outlive the storage it refers to (`SAFE-LIFE-002`).

So you no longer get a dangling pointer silently; you must keep the referent alive.

**Safe Pattern**: allocate on the heap when the object must outlive the current scope:

```ch
interface Speaker {
    func say_hi(&self)
}

struct Robot {
    var id : int
}

impl Speaker for Robot {
    func say_hi(&self) {
        println(`Beep boop, I am Robot ${self.id}`)
    }
}

public func main() : int {
    unsafe {
        var robot_ptr = new Robot { id : 100 }
        var speaker : dyn Speaker = dyn<Speaker>(*robot_ptr)

        speaker.say_hi()

        // Clean up when done
        delete robot_ptr
    }
    return 0
}
```

## Multiple Interface Implementation

A single struct can implement as many interfaces as needed:

```ch
interface Speaker {
    func say_hi(&self)
}

interface Printable {
    func print(&self)
}

struct MultiTool {
    var data : int
}

impl Speaker for MultiTool {
    func say_hi(&self) {
        println("Hi from MultiTool")
    }
}

impl Printable for MultiTool {
    func print(&self) {
        println(`MultiTool: ${self.data}`)
    }
}
```

## Interface with Inheritance

When a struct inherits from another struct, it can implement different interfaces at each level:

```ch
interface Speaker {
    func say_hi(&self)
}

interface Printable {
    func print(&self)
}

struct Animal {
    var age : int
}

impl Speaker for Animal {
    func say_hi(&self) {
        println("Animal sound")
    }
}

struct Dog : Animal {
    var name : std::string_view
}

// Dog inherits Speaker from Animal
// But can also implement additional interfaces
impl Printable for Dog {
    func print(&self) {
        println(`Dog: ${self.name}, age ${self.age}`)
    }
}
```
