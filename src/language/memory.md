# Memory

Chemical handles object lifetime through **automatic destructors**.

### Automatic Destructors
When a value goes out of scope, the compiler automatically calls its destructor if the type defines one with `@delete`. The destructor runs exactly once.

```ch
struct Resource {
    var data : *mut void

    @delete func delete(&mut self) {
        unsafe {
            free(data)
            printf("Resource freed automatically!\n")
        }
    }
}

func process() {
    unsafe {
        var res = Resource { data : malloc(1024) }
        // ... use res ...
    } // res.delete() is called automatically here
}

public func main() : int {
    process()
    return 0
}
```

## Move & Copy Semantics

Chemical decides what happens on assignment from the type itself.

### Plain Types (Bitwise Copy)

A struct is copied bit by bit when all of its fields are `Copy` and it has no destructor (no drop glue). Both names stay usable:

```ch
struct Point {
    var x : int
    var y : int
}

public func main() : int {
    var a = Point { x : 10, y : 20 }
    var b = a  // Bitwise copy, both a and b are usable
    if(a.x != b.x) { return 1 }
    return 0
}
```

### Movable Types

Structs with a destructor (`@delete`) own something, so they are **moved** instead of copied. When assigned, ownership transfers and the original becomes invalid:

```ch
struct MoveObj {
    var i : int

    @delete
    func delete(&mut self) { }
}

public func main() : int {
    var a = MoveObj { i : 32 }
    var b = a   // a is MOVED into b, a is now invalid
    // using a here is an error: SAFE-MOVE-001
    return b.i  // b's destructor runs at the end of main
}
```

### Copy Types

`Copy` is a marker interface from `core` (`impl Copy for Pair {}`). It says a type's bits may be duplicated, and generic code can require it with `where T: Copy`. Because `Copy` is defined in `core`, code that names it must import `core` (or `std`, which imports `core`). Primitives, pointers, references and arrays of `Copy` types are already `Copy`. A type with a destructor can never be `Copy`, because two copies would free the same resource. Plain structs already behave as copies on assignment, so the marker mostly matters as a generic bound.

### Move/Copy Behavior Summary

| Type          | Mechanism      | Assignment Behavior              |
|---------------|----------------|----------------------------------|
| Plain struct  | None           | Bitwise copy, both usable        |
| Owning struct | `@delete`      | Move ownership, original invalid |
| `Copy` type   | `impl Copy`    | Bitwise copy, both usable        |
