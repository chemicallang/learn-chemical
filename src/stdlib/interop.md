# interop: C & C++ Integration

One of Chemical's greatest strengths is its direct relationship with the C programming language.

## Calling C from Chemical

Declare a C function's signature with the `@extern` attribute and no body. Calls require an `unsafe` context.

```ch
@extern
public func getpid() : int

public func main() {
    unsafe {
        var pid = getpid()
        println(`pid=${pid}`)
    }
}
```

### C-Compatible Types

When interacting with C, use the C-compatible named types to keep binary layout identical:

- `char`, `short`, `int`, `long`, `longlong`
- `uchar`, `ushort`, `uint`, `ulong`, `ulonglong`
- `float`, `double`, `*void` and other pointer types

The `cstd` module adds fixed-width and standard aliases such as `int8_t`, `uint32_t`, `size_t` and `intptr_t` when you need an exact width.

## C Structs

Mark a struct as `@extern` when it mirrors a C struct. Add `@repr("C")` to make the field order and padding follow the C ABI.

```ch
@repr("C")
@extern
struct CPoint {
    var x : int
    var y : int
}

public func main() {
    var pt = CPoint { x : 1, y : 2 }
    println(`pt=${pt.x},${pt.y}`)
}
```

## How C Translation Works

When you build a Chemical project, the compiler performs these steps:

1. **Parsing**: Reads your `.ch` files into an AST.
2. **Semantic Analysis**: Checks types, visibility and safety rules.
3. **C Generation**: Translates the Chemical AST into C99/C11 code.
4. **C Compilation**: Hands the generated C to a back-end such as Clang or TinyCC to produce the final binary.

### Benefits of This Approach

- **Portability**: Chemical runs anywhere a C compiler exists.
- **Performance**: You get the optimizer of a mature C compiler.
- **Interoperability**: Linking an existing C or C++ library is a build-system concern, handled in `build.lab`.

## Translating C to Chemical

The compiler can also generate Chemical bindings from a C module. In a `build.lab` script, create a C file module with `ctx.c_file_module(...)` and pass it to `ctx.translate_to_chemical(module, output_path)`; the output is a `.ch` file with the translated declarations.
