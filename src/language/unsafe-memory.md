# Unsafe Memory

As a systems language, Chemical gives you direct control over memory when needed, while offering safer abstractions for everyday tasks. Raw pointer operations live behind an explicit `unsafe` boundary.

## Pointers and References

### References (`&`)
References are safe, non-null pointers managed by the language.
- `&T`: Immutable reference.
- `&mut T`: Mutable reference.

### Pointers (`*`)
Pointers are raw memory addresses, similar to C pointers. They are **unsafe** to dereference.
- `*T`: Immutable pointer.
- `*mut T`: Mutable pointer.

In Chemical, the `&` operator on a value takes a reference. To take a raw pointer, use `&raw` instead.

### Taking Addresses

```ch
public func main() : int {
    var i = 2
    var j = &raw mut i      // Mutable pointer to i
    unsafe { *j = *j + 1 }  // Modify through the pointer
    return i               // 3
}
```

### Double Dereference

```ch
public func main() : int {
    var i = 123
    var j = &raw i
    var k = &raw j         // k : **int
    return unsafe(**k)     // Dereference twice to get the original value
}
```

### Address of Dereference

```ch
public func main() : int {
    var i = 234
    var k = unsafe(*&raw i)  // Dereference immediately after taking the address
    return k                // 234
}
```

### Pointer Notation

```ch
public func main() : int {
    var i = 345
    var j = &raw i
    var k = unsafe(&raw *j)  // Address of the dereferenced value
    return unsafe(*k)        // 345
}
```

#### Pointer Arithmetic
Chemical supports standard pointer arithmetic inside `unsafe`.

**Basic Operations:**
- `ptr + n` / `ptr - n`: Offset the pointer by N elements.
- `ptr1 - ptr2`: Calculate the distance between two pointers of the same type.
- `ptr++` / `ptr--`: Increment or decrement the pointer by one element.
- `ptr[index]`: Array-style access via pointers.

```ch
public func main() : int {
    var arr = [10, 20, 30, 40, 50]
    var ptr = &raw arr[0]
    unsafe {
        if(*ptr != 10) { return 1 }
        ptr++                  // Move to next element
        if(*ptr != 20) { return 2 }
        ptr++
        if(*ptr != 30) { return 3 }
        ptr--                  // Move back
        if(*ptr != 20) { return 4 }
    }
    return 0
}
```

### Pointer Subtraction

Calculate the distance between two pointers:

```ch
public func main() : int {
    var arr = [10, 20, 30, 40, 50]
    unsafe {
        var ptr1 = &raw arr[0] + 2   // Points to arr[2]
        var ptr2 = &raw arr[0]       // Points to arr[0]
        var diff = ptr1 - ptr2       // 2
        if(diff != 2) { return 1 }
    }
    return 0
}
```

### Pointer Comparison

Comparing pointers is safe; only arithmetic and dereferencing need `unsafe`:

```ch
public func main() : int {
    var arr = [10, 20, 30, 40, 50]
    var ptr1 = &raw arr[2]
    var ptr2 = &raw arr[0]
    var ptr3 = &raw arr[2]

    if(!(ptr1 > ptr2)) { return 1 }
    if(!(ptr2 < ptr1)) { return 2 }
    if(ptr1 == ptr2) { return 3 }
    if(!(ptr1 == ptr3)) { return 4 }  // same address
    return 0
}
```

### Index Operator on Pointers

Access memory like an array through pointers:

```ch
public func main() : int {
    var arr = [10, 20, 30]
    var ptr = &raw arr[0]
    unsafe {
        if(ptr[0] != 10) { return 1 }
        if(ptr[1] != 20) { return 2 }
        if(ptr[2] != 30) { return 3 }
    }
    return 0
}
```

### Pointer Access After Arithmetic

Access struct members after pointer arithmetic:

```ch
struct Point { var a : int; var b : int }

public func main() : int {
    var p = Point { a : 22, b : 33 }
    const j = &raw p
    unsafe {
        const k = j + 1
        const d = k - 1
        if(d.a != 22 || d.b != 33) { return 1 }
    }
    return 0
}
```

### Dereferencing Function Return Values

Directly dereference and assign to pointers returned from functions:

```ch
func ret_ptr(ptr : *mut int) : *mut int {
    return ptr
}

public func main() : int {
    var i = 20
    unsafe { *ret_ptr(&raw mut i) = 30 }
    return i   // 30
}
```

## Type Reflection: `sizeof` and `alignof`

Use these built-in macros to get memory characteristics of any type. They return an unsigned integer size.

### Basic Usage

- `sizeof(T)`: Returns the size of type `T` in bytes.
- `alignof(T)`: Returns the alignment requirement of type `T`.

```ch
public func main() : int {
    var size = sizeof(int)    // 4
    var align = alignof(long) // 4 or 8 depending on platform
    if(size != 4) { return 1 }
    if(align != 4 && align != 8) { return 2 }
    return 0
}
```

### Platform-Specific Sizes

```ch
public func main() : int {
    var size = sizeof(long)
    var expected = 4
    comptime if(def.is64Bit) {
        comptime if(def.windows) {
            expected = 4  // Windows 64-bit: long is still 4 bytes
        } else {
            expected = 8  // Linux/Mac 64-bit: long is 8 bytes
        }
    } else {
        expected = 4
    }
    if(size == expected) { return 0 }
    return 1
}
```

### Use in Comptime Functions

```ch
comptime func <T> comptime_size_of() : ubigint {
    return sizeof(T)
}

comptime func <T> comptime_align_of() : ubigint {
    return alignof(T)
}

public func main() : int {
    if(comptime_size_of<int>() != 4) { return 1 }
    return 0
}
```

## Unsafe Blocks

Operations that could potentially crash the program (like manual memory management or pointer dereferencing) must be wrapped in an `unsafe` block. This serves as a "warning sign" in your code.

`unsafe` only permits inherently unchecked operations (raw-pointer dereference, indexing and arithmetic, FFI calls, inline assembly). It does not turn off ownership, initialization or borrow checking.

```ch
public func main() : int {
    unsafe {
        var ptr = malloc(16) as *mut int
        *ptr = 100
        free(ptr)
    }
    return 0
}
```

## Manual Allocation

Chemical provides keywords for manual memory management within unsafe blocks:

### `new` - Basic Allocation

```ch
public func main() : int {
    unsafe {
        // Allocate memory for a type
        var x = new int
        *x = 13
        // dealloc only calls free, you can also use delete
        dealloc x
    }

    unsafe {
        // Works with const too
        const y = new int
        *y = 13
        // int does not have a destructor, so delete only performs free
        delete y
    }
    return 0
}
```

### `new` - Pointer Types

```ch
public func main() : int {
    var x = new *int
    var y = 13
    unsafe {
        *x = &raw y
        const ptr = *x
        if(*ptr != 13) { return 1 }
        delete x
    }
    return 0
}
```

### `new` - With Struct Types

`new T` returns **uninitialized** memory, the same as `malloc(sizeof(T))`. It is not zeroed; initialize every field (or use `zeroed<T>()`) before reading.

```ch
struct MyStruct { var a : int; var b : int }

public func main() : int {
    unsafe {
        // Allocate without initialization
        var x = new MyStruct
        x.a = 234
        x.b = 111
        delete x
    }

    unsafe {
        // Allocate with initialization
        var y = new MyStruct { a : 10, b : 20 }
        if(y.a != 10) { return 1 }
        delete y
    }
    return 0
}
```

### `new` - With Constructor

```ch
struct Player {
    var name : *char
    @constructor
    func new(name : *char) : Player {
        return Player { name : name }
    }
    @delete func delete(&mut self) { }
}

public func main() : int {
    unsafe {
        var p = new Player("Antigravity")
        if(p.name[0] != 'A') { return 1 }
        delete p
    }
    return 0
}
```

### `new` - Namespaced Types

```ch
namespace myns {
    struct MyStruct { var a : int; var b : int }
}

public func main() : int {
    var x = new myns::MyStruct
    unsafe {
        x.a = 821
        x.b = 2834
        delete x
    }
    return 0
}
```

### Placement `new`

Construct an object at a specific memory address without allocating new memory:

```ch
struct MyStruct { var a : int; var b : int }

public func main() : int {
    unsafe {
        // Allocate raw memory
        var ptr = malloc(sizeof(MyStruct)) as *mut MyStruct

        // Construct at that location
        var x = new (ptr) MyStruct { a : 87, b : 33 }

        if(x.a != 87) { return 1 }

        // destruct + free
        delete ptr
    }
    return 0
}
```

### Placement `new` with Constructor

```ch
struct Player {
    var name : *char
    @constructor
    func new(name : *char) : Player {
        return Player { name : name }
    }
    @delete func delete(&mut self) { }
}

public func main() : int {
    unsafe {
        var ptr = malloc(sizeof(Player)) as *mut Player
        new (ptr) Player("Alice")
        if(ptr.name[0] != 'A') { return 1 }
        // destruct + free
        delete ptr
    }
    return 0
}
```

### Placement `new` Without Variable

```ch
struct MyStruct { var a : int; var b : int }

public func main() : int {
    unsafe {
        var ptr = malloc(sizeof(MyStruct)) as *mut MyStruct
        new (ptr) MyStruct { a : 12, b : 43 }
        if(ptr.a != 12) { return 1 }  // Access directly through ptr
        // destruct + delete
        delete ptr
    }
    return 0
}
```

### Placement `new` with Variants

```ch
variant OptInt {
    Some(value : int)
    None()
}

public func main() : int {
    unsafe {
        var ptr = new OptInt
        new (ptr) OptInt.Some(763)

        var Some(value) = *ptr else return 1
        if(value != 763) { return 2 }

        // destruct + free
        delete ptr
    }
    return 0
}
```

### Reusing memory using placement `new`

`destruct` and then placement `new` can be used to re-initialize a pointer to a struct. It allows reusing already allocated memory, instead of using `malloc` or `new` to allocate again.

```ch
struct MyStruct { var a : int; var b : int }

public func main() : int {
    unsafe {
        var ptr = malloc(sizeof(MyStruct)) as *mut MyStruct
        new (ptr) MyStruct { a : 12, b : 43 }

        // destruct MyStruct, without calling free
        destruct ptr

        // reinitialize the memory
        new (ptr) MyStruct { a : 10, b : 98 }

        if(ptr.a != 10) { return 1 }
        // finally destruct + delete
        delete ptr
    }
    return 0
}
```

## Deallocation

- `dealloc ptr`: Frees memory, only frees memory
- `destruct ptr`: Calls the destructor for a struct (does not free the memory)
- `delete ptr`: Calls the destructor and then frees the memory

```ch
struct Player {
    var name : *char
    @constructor
    func new(name : *char) : Player {
        return Player { name : name }
    }
    @delete func delete(&mut self) { }
}

public func main() : int {
    unsafe {
        var x = new int
        dealloc x
    }

    unsafe {
        // For structs with destructors
        var p = new Player("Alex")
        delete p  // Calls Player's destructor and then free
        // warning: if you use dealloc with p, the destructor won't be called
        // warning: if you use destruct with p, free won't be called
    }
    return 0
}
```

## Zeroed and Deferred Initialization

`zeroed<T>()` produces an all-zero value for types that are safe to zero (`T: Zeroable`). `MaybeUninit<T>` holds storage that may not be initialized yet, and `ManuallyDrop<T>` suppresses the destructor.

```ch
public func main() : int {
    var buf = zeroed<[256]char>()  // all bytes zero
    if(buf[0] != 0) { return 1 }

    // Write, then take the value out (caller must know it is initialized)
    var slot = std::maybe_uninit<int>()
    slot.write(42)
    var v = unsafe { slot.assume_init() }

    // Suppress the destructor, then take the value back out
    var md = std::manually_drop(v)
    var out = unsafe { md.take() }

    if(out != 42) { return 2 }
    return 0
}
```
