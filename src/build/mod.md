# chemical.mod

`chemical.mod` is the short module manifest used by most Chemical projects. It
declares a module's name, where its sources live, and what it depends on. The
compiler converts it to a `build.lab` build script internally, so you get the
build system without writing build code yourself.

Use a `build.lab` instead when the build has to be dynamic (for example, when the
set of files depends on an argument). See [Writing build.lab](build_lab.md).

## A complete example

_chemical.mod_

```chmod
application my_app

source "src"

import cstd
import std
```

_src/main.ch_

```ch
public func main(argc : int, argv : *mut *mut char) : int {
    unsafe { printf("Hello from my_app\n") }
    return 0
}
```

Build and run it:

```bash
chemical chemical.mod -o my_app.exe
./my_app.exe
```

## Package declaration

The first statement declares what kind of package this is:

| Declaration | Meaning |
| :--- | :--- |
| `application <name>` | An executable. Its `main` is not name-mangled. |
| `module <name>` | A library. Its `main` (if any) is name-mangled so it cannot clash with another module. |
| `library <name>` | A synonym for `module`. |

`module` and `library` behave identically. A module name may be scoped with `.`
or `::`, as in `module my_scope.my_lib` or `module my_scope::my_lib`.

There is no module-level version directive; versions only appear on imports.

## Directives

| Directive | Purpose |
| :--- | :--- |
| `source "<path>"` | Add a `.ch` file, or a directory searched recursively for `.ch` files. Repeatable. |
| `import <module>` | Depend on another module. |
| `link "<name>"` | Link a system library. |
| `link path "<dir>"` | Add a library search directory. |
| `link c "<file.c>"` | Compile a C file and link it into the program. |
| `include "<dir>"` | Add a C/C++ include directory. |
| `ship "<path>"` | Copy a file or directory next to the output executable. |
| `option <key> = <value>` | Set a validated module option. |
| `index_with "<name>"` | Mark the module as indexed by a compiler plugin indexer. Repeatable. |
| `interface <Name>` | Register a compiler (CBI) interface. Used by compiler plugins. |

The effect options (`no_panic`, `no_alloc`, `no_unsafe`, `no_blocking`, `pure`)
can also be written without `option`, for example `no_panic = true`.

`link c` accepts a braced block of extra include directories:

```chmod
link c "src/helper.c" { include "vendor/include" }
```

## A fuller example

This `chemical.mod` uses the common directives together. It builds an
application whose `src` directory is always compiled, whose `win` directory is
only compiled on Windows, and that depends on a sibling module:

```chmod
application my_app

source "src"
source "win" if windows

import cstd
import std
import "../my_other_lib"

include "vendor/include"
link path "./vendor/lib"
link "m" if posix
link c "src/helper.c"

ship "res/icon.txt"

option host = "native"
option no_panic = false
```

- `source` paths are relative to the `.mod` file, and a directory is scanned
  recursively. A conditional `source` is only compiled when the condition holds.
- `import "../my_other_lib"` loads a local module. That directory must contain
  its own `chemical.mod` or `build.lab`.
- `include` adds a C/C++ include directory; `link path` adds a library search
  directory; `link` links a system library; `link c` compiles and links a C file.
- `ship` copies resources next to the output executable.
- `option` sets module options (see below).

## Imports and dependencies

A bare name (`import std`) imports a bundled library. A quoted path imports a
local module. Either form can be guarded:

```chmod
import "../platform/win" if windows
```

Remote imports are supported for modules hosted on GitHub, for example
`import "github.com/owner/repo" version "1.0.0"`. Branch, commit, orphan-branch
and subdirectory metadata can follow the path, and an `if` guard always comes
last.

## Linking C code

`link c` compiles a C file to an object and links it. Chemical does not read the
C file, so declare the functions you call yourself:

```ch
@extern
public func helper_sum(a : int, b : int) : int
```

## Options

Valid option keys:

| Key | Value |
| :--- | :--- |
| `host` | `"js"` or `"native"` |
| `stack_protector` | `"none"`, `"standard"`, `"strong"`, `"all"` |
| `no_panic`, `no_alloc`, `no_unsafe`, `no_blocking`, `pure` | `true` or `false` |
| `optimization_level` | integer 0–3 |

String values must be quoted. `optimization_level` is registered but currently
rejects every value with a parser error, so use `--mode`/`-m` on the command
line instead.

`define` is not available in `chemical.mod`; it is a `build.lab` API. Use a
`build.lab` if you need custom compile-time definitions.

## No top-level imports in `.ch` files

You never write `import` at the top of a `.ch` file. Imports belong to the module
manifest. Every file in the module sees the same imports, and two files in the
same module can see each other's public symbols automatically.

Because of that, a single `.ch` file compiled on its own has no imports; it must
declare any external function it calls (see
[Command Line Basics](../buildsystem/command_line_basics.md)).
