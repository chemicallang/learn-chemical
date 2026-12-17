# Command Line Basics

You can absolutely build a Chemical source file without a `chemical.mod` or `build.lab` file.

Create a file `main.ch` with the contents:

```chemical
@extern
public func printf(format : *char, _ : any...) : int

public func main() : int {
    unsafe(printf("Hello World\n"))
    return 0
}
```

You can use the following command to turn it into an executable:

> chemical main.ch -o main.exe && ./main.exe

This should print `Hello World` in the command line.

Note that calling an external C function is an unsafe operation, which is why the call is wrapped in `unsafe(...)`. Code that stays inside Chemical's own standard library does not need this.

However, a single file does not allow multiple modules: you also cannot import other modules in this single source file (this may change).

### How Modules work in Chemical

Chemical has a very minimal module system. A module in `chemical` contains source files and a build file.

There are two kinds of build files:

- `chemical.mod` (used in most projects)
- `build.lab` (used in mostly advanced projects)

#### chemical.mod

Let's look at the contents of a simple `chemical.mod` file, which prints `Hello World` using a declaration imported from the `std` module:

_chemical.mod_

```ini
module main

// this file must be present relative to this file
// you can also mention a path to a directory to include all nested .ch files
source "main.ch"

// this imports the std module
import std
```

_main.ch_

```ch
public func main() : int {
    println("Hello World")
    return 0
}
```

Here the `main.ch` file is a sibling of the `chemical.mod` file. The directory structure is:

> _my_module_
>
> - `main.ch`
> - `chemical.mod`

When you invoke the compiler you must pass the build file (`chemical.mod` or `build.lab`) as the argument, for example:

> chemical chemical.mod -o main.exe && ./main.exe

Use `import cstd` instead if you need C standard library functions such as `printf`. Even when the declaration comes from `cstd`, calls to extern functions still need `unsafe(...)`.

#### Adding a relative module

We created a `chemical.mod` file above; we can make these changes to add another module named `mylib`:

_chemical.mod_

```ini
module main

// this file must be present relative to this file
source "main.ch"

// this imports the std module
import std

// this imports a module from the "./mylib" directory
import "./mylib"
```

You should add a `mylib` directory, a sibling of `main.ch`, which contains its own `chemical.mod` file.

#### Important Command Line Options

| Command Option |                     Description                      |
| -------------- | :--------------------------------------------------: |
| -o             |                path of the output file                |
| -c             | only generate object files (module objects go to the build directory, e.g. `build/modules/main/object.o`; `-o` does not change their path) |
| -v             |                turn on verbose output                |
| -bm            |        measure the time taken by compilation         |
| --build-dir    |           this configures build directory            |
| --lto          |            enable link time optimization             |
| --no-cache     |                 disable using cache                  |
| -target <t>    | specify the target for which code is being generated |
| --assertions   |     turn on assertions to verify generated code      |

Note that `-v` means verbose output; use `--version` to print the compiler version.

#### Release Modes

These five release modes are available (more to be added):

- _debug_
  - Default debug mode
  - No optimizations are performed
  - Embeds debug information in the executable
- _debug_quick_
  - No optimizations are performed
  - Does NOT embed debug information
  - Tries to output and run the executable as fast as possible
- _debug_complete_
  - No optimizations are performed
  - Embeds debug information
  - Generates slower code for better debugging
  - Takes more time to compile
  - Debugs every aspect of compilation, for example compiler binding
    libraries are also compiled in debug mode
- _release_small_
  - Optimizations are performed
  - Generates code that prefers size over performance
- _release_fast_
  - Optimizations are performed
  - Release mode, generates code that prefers performance over size

The release modes act as a base configuration for your executable. For example, you can use `-g` with any of the modes to embed debug information.

To use a mode you must pass the `--mode` parameter on the command line:

> chemical chemical.mod -o main.exe --mode debug_complete

### Translating Chemical To C

You can translate Chemical to C. The compiler outputs clean, readable C code that is performant; the C translation is constantly being improved.

Use the following command to translate just one file to C:

> chemical main.ch -o main.c

### Translating C To Chemical (experimental)

You can translate C to Chemical: the compiler parses C code using Clang and outputs Chemical code.

This requires the compiler executable built with the Clang/LLVM backend (the TinyCC-based `TCCCompiler` cannot do it). The translation is experimental: in the current build it may emit little or nothing, even for declaration-only input, and this is being tracked as a compiler bug.

The intended command is:

> chemical main.c -o main.ch

### Translating chemical.mod To build.lab

You can also translate a `chemical.mod` file to `build.lab` like this:

> chemical chemical.mod -o build.lab

Behind the scenes the Chemical compiler converts all `.mod` files to lab files. This improves performance and makes it easy to import `.mod` files in lab files.

### Emitting LLVM IR And Assembly

You can emit LLVM IR for a Chemical source file as well, which you can use to analyze the generated code.

These are the command line options available for this:

| Command Option   |                      Description                       |
| ---------------- | :----------------------------------------------------: |
| --out-ll <path>  |           specify a output path for llvm ir            |
| --out-asm <path> | output path for assembly (currently broken: may write no file) |
| --out-ll-all     | auto generate llvm ir for every module being compiled  |
| --out-asm-all    | auto generate assembly for every module (currently broken: empty or missing `.s` files) |

Apart from these, there are options which further help:

| Command Option |                               Description                                |
| -------------- | :----------------------------------------------------------------------: |
| --debug-ir     |        the ir is debug, this allows for generation of invalid ir         |
| --build-dir    | although this configures build directory, but that's where out-ll-all go |

Here are some examples using these options:

```bash
chemical main.ch -o main.exe --out-ll main.ll

chemical chemical.mod -o main.exe --out-ll-all

chemical chemical.mod -o main.exe --build-dir build --debug-ir --out-ll-all
```

`--out-bc` also exists for emitting bitcode.
