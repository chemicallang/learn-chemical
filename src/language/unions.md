# Unions

Unions are low-level memory structures where all members share the same memory location. They are primarily used for C interoperability or extreme memory optimization and are generally **unsafe**.

### Basic Unions

```ch
union IntFloat {
    var i : int
    var f : float
}

func demo() {
    var u = IntFloat { i : 42 }
    unsafe {
        println(`i = ${u.i}`)
        // u.f reinterprets the same bytes as float
    }

    // when you try to initialize a union, you must initialize only a single member
    // ❌ error: only a single member can be initialized
    // var u2 = IntFloat { i : 234, f : 0.324f }
}
```

> [!CAUTION]
> **Reading** a union member is always `unsafe` (the compiler does not track which member is active), and reading a different member than the one that was set is **undefined behavior**.

### Unions with Nested Structs

Unions can contain anonymous structs for complex layouts:

```ch
union Storage {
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

### Methods on Unions

Unions can have methods just like structs. Reading a union member inside a method still needs an `unsafe` boundary:

```ch
union IntFloatUnion {
    var a : int
    var b : float

    func give_int(&self) : int {
        return unsafe(a)
    }

    func give_float(&self) : float {
        return unsafe(b)
    }
}

func demo() {
    var u = IntFloatUnion { a : 12 }
    println(`int = ${u.give_int()}`)  // 12
}
```
