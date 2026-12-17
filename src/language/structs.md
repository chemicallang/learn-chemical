# Structs

Structs are the primary way to organize data in Chemical. They are contiguous blocks of memory.

### Definition and Initialization

```ch
struct Point {
    var x : float
    var y : float
}

func demo() {
    var p = Point { x : 10.0f, y : 20.0f }
}
```

When you declare a struct variable without an initializer, Chemical does not zero it out. Reading a field before it
has been assigned reads garbage, and for types with a destructor the compiler rejects the read outright:

```ch
struct Point {
    var x : int
    var y : int
}
func demo() {
    var p : Point
    // ❌ p.x and p.y are uninitialized garbage here
    p = Point { x : 1, y : 2 }
    println(`${p.x}, ${p.y}`)
}
```

When you use the brace initializer, every field that has no default value must be initialized, otherwise the
compiler produces an error:

```ch
struct Point {
    var x : int
    var y : int
}
func demo() {
    // ❌ Invalid: the compiler will ask you to initialize the y field
    // var z = Point { x : 1 }
    var z = Point { x : 1, y : 2 }
}
```

You can give field `y` a default value; the compiler will then no longer force you to initialize it

```ch
struct Point {
    var x : int
    var y : int = 99
}

func demo() {
    var p = Point { x : 10 }
    // p.y is 99 here
}
```

When the compiler can infer the type of the struct, you can use braces without the type to initialize it

```ch
struct Point {
    var x : int = 10
    var y : int = 20
}
func demo() {
    var p : Point = {}
    // p.x is 10 and p.y is 20

    var p2 : Point = { x : 20 }
    // p2.x is 20 and p2.y is also 20
}
```

### Struct and Union members

structs can contain anonymous structs for complex layouts:

```ch
struct Storage {
    struct {
        var data : *char
        var length : size_t
    } heap;
    struct {
        var buffer : [16]char
        var length : uchar
    } sso;
}

func demo() {
    var s : Storage
    unsafe {
        s.sso.buffer[0] = 'H'
        s.sso.length = 1
    }
}
```

### Constructors

You can use constructors to initialize structs, which comes in handy for structs that have a lot of fields.
In Chemical, constructors are just functions that return an object of the struct, marked with `@make` or
`@constructor`. You call them with the struct name, like `Point(10, 20)`.

`@make` and `@constructor` mark constructor **functions**, not the struct itself. Applying `@make` to a
struct is a parser error.

Once a struct has a constructor, direct initialization with `T{}` or `T{field: val}` is disabled unless the
struct also has `@direct_init`. With `@direct_init`, every field without a default value must still be
initialized.

The dotted form `T.name(...)` only works when the constructor is named `name`: `T.make()` needs a
constructor called `make`, while a constructor called `from_sum` is called as `T.from_sum(...)`. The plain
`T(...)` form works for any constructor name.

Constructor functions should have distinct names. If two constructors accept the same argument types, the first one
(that appears first at the top) is called.

```ch
struct Point {
    var x : int
    var y : int

    @make
    func make() {
        // you must return an object of Point
        return Point { x : 10, y : 20 }
    }

    @make
    func make2(value : int) {
        // constructors automatically have return type of the struct, therefore you don't need to mention it
        return { x : value, y : value }
    }

}

func demo() {
    // calls the first function, which has @make annotation, that can accept given arguments
    var p = Point()
    // p.x is 10, p.y is 20

    var p2 = Point(99)
    // p2.x is 99, p2.y is 99
}
```

With `@direct_init`, brace initialization stays available alongside the constructors:

```ch
@direct_init
struct Pair {
    var a : int
    var b : int

    @make
    func from_sum(sum : int) {
        return { a : sum / 2, b : sum / 2 }
    }
}

func demo() {
    var p = Pair { a : 4, b : 6 } // allowed by @direct_init
    var q = Pair.from_sum(10)    // q.a is 5, q.b is 5
    var r = Pair(10)            // same constructor, called through the type name
}
```

### Automatic Constructor Generation

The compiler will generate a constructor for you, as long as it can. There are these rules compiler follows

1 - Every member of the struct has a known default value
2 - Every inherited struct can be initialized via default values or has a default constructor

If these are true, compiler generates a default constructor for you.

```ch
// will generate an automatic constructor
struct Auto {}

// will generate an automatic constructor
struct Auto2 {
    var a : int = 10
    var b : int = 20
}

// ❌ will not generate an automatic constructor
// because default value for b is missing
struct Auto3 {
    var a : int = 10
    var b : int
}

// will generate an automatic constructor
struct Inherited {
    var a : int = 10
    var b : int = 20
}

// will generate an automatic constructor, that'll automatically initialize the Inherited struct
struct Auto4 : Inherited {

}

struct Inherited2 {
    var a : int
    var b : int
    @make
    func make() {
        return { a : 10, b : 20 }
    }
}

// will generate an automatic constructor because Inherited2 has a default constructor
struct Auto5 : Inherited2 {

}

// no default/automatic constructor, default value for b is missing
struct Inherited3 {
    var a : int = 10
    var b : int
}

// ❌ will not generate an automatic constructor
// because Inherited3 doesn't have a default constructor
struct Auto6 : Inherited3 {

}

func demo() {
    var a = Auto()
    var a2 = Auto2()
    var a4 = Auto4()
    var a5 = Auto5()
}
```

#### Nested Struct Initialization

When a struct has a default constructor (compiler generated or manual), It is called automatically when initializing.

```ch
// if you omit the default value for b, this would fail
struct DefaultValues {
    var a : int = 10
    var b : int = 20
}
struct Container {
    var d : DefaultValues
}
func demo() {
    var c = Container {}
    // c.d.a is 10 and c.d.b is 20

    // making it explicit
    var c2 = Container { d : DefaultValues() }
}
```

Since the same brace syntax is used in constructors, there is no difference

```ch
struct InnerStruct {
    var value : int = 5
}
struct Container {
    var inner : InnerStruct  // Has default constructor
    @make
    func make() {
        return {} // compiler automatically calls InnerStruct's default constructor
    }
}
func demo() {
    var c = Container()
    // c.inner.value is 5
}
```

### Methods

Methods can be inside structs, unions or variants, so we'll discuss them here once

```ch
struct Point {
    var a : int
    var b : int

    func sum(&self) : int {
        return a + b;
    }
}
func demo() {
    var a = Point { a : 10, b : 20 }
    var s = a.sum() // is 30
}
```

You need to have mutable implicit self argument, if you want to mutate the members of the structs
```ch
struct Point {
    var a : int
    var b : int

    // if you write &self, compiler will error out
    func set_both(&mut self, value : int) {
        a = value
        b = value
    }
}
func demo() {
    var a = Point { a : 10, b : 20 }
    a.set_both(0)
}
```

### Struct Inheritance
Chemical supports **single struct inheritance**. A derived struct inherits all members and functions of its base.

```ch
struct Animal {
    var a : int
    var b : int
}

struct WalkingAnimal : Animal {
    var speed : int
}

struct Dog : WalkingAnimal {
    var c : int
    var d : int
}
```

#### Inheritance Initialization Syntax

When creating an instance of a derived struct, you must explicitly initialize all levels:

```ch
func demo() {
    var d = Dog {
        WalkingAnimal : WalkingAnimal {
            Animal : Animal { a : 30, b : 40 },
            speed : 90
        },
        c : 40,
        d : 40
    }

    // you can omit the types
    var d2 = Dog {
        // inherited struct can be initialized like a member can be
        WalkingAnimal : {
            Animal : { a : 30, b : 40 },
            speed : 90
        },
        c : 40,
        d : 40
    }
}
```

#### Accessing Inherited Members

You can access base struct members directly

```ch
func demo() {
    var d = Dog { WalkingAnimal : WalkingAnimal { Animal : Animal { a : 30, b : 40 }, speed : 90 }, c : 40, d : 40 }
    println(`a = ${d.a}`)          // From Animal: 30
    println(`b = ${d.b}`)          // From Animal: 40
    println(`speed = ${d.speed}`)  // From WalkingAnimal: 90
    println(`c = ${d.c}`)          // From Dog: 40
}
```

#### Methods on Inherited Structs

Methods defined on base structs work on derived structs:

```ch
struct Animal {
    var a : int
    var b : int

    func sum(&self) : int {
        return a + b
    }
}

struct Dog : Animal {
    var c : int
}

func demo() {
    var dog = Dog { Animal : Animal { a : 5, b : 10 }, c : 20 }
    println(`sum = ${dog.sum()}`)  // 15 (calls Animal.sum)
}
```

#### Passing Derived as Base

Derived structs can be passed to functions expecting a reference to the base struct:

```ch
struct Animal {
    var a : int
    var b : int
}
struct Dog : Animal {
    var c : int
}

func get_animal(animal : &Animal) : int {
    return animal.a + animal.b
}

func demo() {
    var dog = Dog { Animal : Animal { a : 3, b : 4 }, c : 5 }
    println(`animal = ${get_animal(&dog)}`)  // Works: &Dog coerces to &Animal
}
```

For a raw pointer parameter (`*Animal`) you must cast explicitly: `get_animal(&dog as *Animal)`.

## Destructors

You can define a destructor for a struct using the `@delete` annotation. This function will be called automatically when an instance goes out of scope or when `destruct` is called.

```ch
struct Resource {
    var name : int
    var raw_handle : *void

    @delete
    func destroy(&self) {
        println(`Cleaning up resource ${self.name}`)
        unsafe {
            // close_handle(self.raw_handle)
        }
    }
}
```

## Destructor Lifecycle

Understanding when `@delete` is called is critical for managing resources.

### Scope Exit

Destructors are called in reverse order of declaration when a scope ends.

```ch
func demo() {
    {
        var a = Resource { name : 1, raw_handle : null }
        var b = Resource { name : 2, raw_handle : null }
    } // b.destroy() called, then a.destroy()
}
```

### Control Flow: `break`, `continue`, `return`

Chemical ensures destructors are called even when exiting a block prematurely.

```ch
func process(error : bool) {
    var res = Resource { name : 1, raw_handle : null }
    if (error) {
        return // res.destroy() is called before returning
    }
}

func drain(done : bool) {
    loop {
        var res = Resource { name : 2, raw_handle : null }
        if (done) {
            break // res.destroy() is called before breaking
        }
    }
}
```

### Moves and Destructors

If an object is **moved** to another variable or passed to a function by value, the original variable is considered "empty" and its destructor will **not** be called.

```ch
func take(res : Resource) { } // res.destroy() called here at end of take()

func example() {
    var a = Resource { name : 1, raw_handle : null }
    take(a) // a is MOVED to 'take', a.destroy() will NOT be called in example()
}
```

### Assignment to Movable Types

When you assign a new value to a variable that already holds a movable object, the **previous** object's destructor is called before the assignment happens.

```ch
func example() {
    var a = Resource { name : 1, raw_handle : null }
    a = Resource { name : 2, raw_handle : null } // a.destroy() ("1") is called here
}
```

You can also run a destructor explicitly, but the operand must be a raw pointer:

```ch
func example() {
    var a = Resource { name : 1, raw_handle : null }
    unsafe { destruct &raw mut a } // runs a.destroy() now
}
```

`destruct &mut a` (a reference) does nothing; the destructor still runs at scope exit. After an explicit
`destruct`, the destructor also runs again at scope exit, so the value is destroyed twice. This is a known
compiler bug, so don't rely on it.
