# Variants

Variants (also known as Tagged Unions) allow a variable to hold one of several different types of data.

### Definition and Layout
A variant consists of a **Tag** (automatically managed integer) and a **Union** of the data associated with each case.

```ch
variant Shape {
    Circle(radius : float)
    Rect(w : float, h : float)
    None()
}
```

### Pattern Matching

Pattern matching is strictly reserved for **Variants**. Case names in a pattern are written without the variant prefix (`Circle(r)`, not `Shape.Circle(r)`).

#### `if (var ...)` Syntax
Extraction and condition in one step.

```ch
variant Shape {
    Circle(radius : float)
    Rect(w : float, h : float)
}

func demo(my_shape : Shape) {
    if (var Circle(r) = my_shape) {
        println(`Radius is ${r}`)
    }
}
```

#### switch Syntax
```ch
variant Shape {
    Circle(radius : float)
    Rect(w : float, h : float)
}

func area(my_shape : Shape) : float {
    switch (my_shape) {
        Circle(r) => return 3.14f * r * r
        Rect(w, h) => return w * h
        default => return 0.0f
    }
}
```

#### The `else` Unwrapping
Used for quick data extraction. If the variant doesn't match the case, the `else` block is executed (must return, panic, or skip).

```ch
variant Shape {
    Circle(radius : float)
    Rect(w : float, h : float)
}

func radius(my_shape : Shape) : float {
    var Circle(r) = my_shape else unsafe { unreachable }
    return r
}
```

### Type Testing with `is`
Check the state without extracting data.
```ch
variant Shape {
    Circle(radius : float)
    Rect(w : float, h : float)
}

func is_circle(my_shape : Shape) : bool {
    return my_shape is Shape.Circle
}
```

> [!IMPORTANT]
> Because Variants use a tag and union layout, they are highly memory-efficient, consuming only as much space as the largest case + the tag.

### Methods in Variants

Variants can have methods that operate on their internal data:

```ch
variant FuncInVariant {
    First(value : int)
    Second(value : int)

    func get(&self) : int {
        switch(self) {
            First(value) => return value
            Second(value) => return value
        }
    }
}

func demo() {
    var v = FuncInVariant.First(232)
    println(`value = ${v.get()}`)  // 232
}
```

### Variant Inheritance from Structs

Variants can inherit from structs to share common data across all cases:

```ch
struct Point {
    var a : int = 10
    var b : int = 20

    func multiply(&self) : int {
        return a * b
    }
}

variant Shape : Point {
    Circle(radius : int)
    Rect(width : int, height : int)
}

func demo() {
    var s = Shape.Circle(5)
    println(`a = ${s.a}`)             // 10 (inherited, default initialized)
    println(`b = ${s.b}`)             // 20 (inherited, default initialized)
    println(`mul = ${s.multiply()}`)  // 200
}
```

### Variant Interface Implementation

Variants can implement interfaces with `impl`:

```ch
interface Giver {
    func give(&self) : int
}

variant OptionalInt {
    None()
    Some(value : int)
}
impl Giver for OptionalInt {
    func give(&self) : int {
        switch(self) {
            None() => return -1
            Some(value) => return value
        }
    }
}
```

#### Static Dispatch with Variants

Use generic constraints for zero-cost abstraction:

```ch
func <T : Giver> get_value(v : &T) : int {
    return v.give()
}
```

#### Dynamic Dispatch with Variants

Use `dyn` for runtime polymorphism:

```ch
func process_giver(g : dyn Giver) : int {
    return g.give()
}
```

Putting it together:

```ch
interface Giver {
    func give(&self) : int
}

variant OptionalInt {
    None()
    Some(value : int)
}

impl Giver for OptionalInt {
    func give(&self) : int {
        switch(self) {
            None() => return -1
            Some(value) => return value
        }
    }
}

func <T : Giver> get_value(v : &T) : int {
    return v.give()
}

func process_giver(g : dyn Giver) : int {
    return g.give()
}

func demo() {
    var opt = OptionalInt.Some(42)
    println(`static = ${get_value(&opt)}`)   // 42

    var opt2 = OptionalInt.Some(93)
    println(`dynamic = ${process_giver(dyn<Giver>(opt2))}`)  // 93
}
```
