# Introduction

Chemical is a high-performance, statically typed systems programming language for native and web targets. It pairs low-level control with a clean, readable syntax and first-class tooling.

It combines the strictness and power of C/C++ with a cleaner, more readable syntax, and incorporates an "Astro-like" web development model.

## Key Philosophies

- **No Magic**: Chemical avoids background magic. For example, memory allocation is explicit, giving you full control over performance.
- **Modern Syntax**: A clean, expression-oriented syntax that reduces boilerplate.
- **Seamless Interoperability**: Chemical translates directly to C and also has a fully functional LLVM backend for native performance.
- **Safety by Design**: Strong static typing catches mistakes at compile time, and ownership-based memory safety is being progressively enforced.

## In This Documentation

This book is organized to take you from a curious beginner to a Chemical expert:

1.  **[Getting Started](getting_started.md)**: Install the compiler and build your first program.
2.  **[Language Guide](language/basics.md)**: Explore the core syntax, type system, and memory management.
3.  **[Web Development](web/overview.md)**: Learn how to build websites using static HTML and interactive components (React, Solid).
4.  **[Build System](build/lab.md)**: Learn the `lab` build engine and `chemical.mod` configuration.
5.  **[Standard Library](stdlib/std.md)**: Discover the built-in tools for strings, vectors, maps, and more.

## Quick Look

```ch
public func main() : int {
    println("Hello, Chemical!")
    return 0
}
```

This snippet expects a module whose `chemical.mod` imports `std`; a bare `.ch` file cannot resolve `println` on its own. See [Getting Started](getting_started.md) for the minimal project setup.

Ready to dive in? Let's get started!
