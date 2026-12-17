# Getting Started

Welcome to Chemical! This guide will help you set up your environment and create your first high-performance application.

## 1. Installation

Download and extract the latest ZIP for your platform from the [Releases](https://github.com/chemicallang/chemical/releases) page.

Then open a terminal as Administrator (Windows) or with `sudo` (Linux), move into the extracted folder and run:

```bash
chemical configure
```

This sets the `CHEMICAL_HOME` environment variable and adds the compiler to your `PATH`.

Finally, verify the installation by checking the version:

```bash
chemical --version
```

## 2. Your First Project

Chemical projects are defined by a `chemical.mod` file. This file tells the compiler about your module's name, source directory, and dependencies.

### Create the Structure

Create a new directory and these two files:

**`chemical.mod`**
```ini
application hello_world
source "src"
import std
```

**`src/main.ch`**
```ch
public func main() : int {
    println("Hello, Chemical!")
    return 0
}
```

##### What's happening in the chemical.mod file

`source "src"` adds the `src` directory and every `.ch` file inside it (recursively) to the build.

`import std` brings in the Chemical standard library, which provides `println` and the other core types.

##### Where are all the imports?

Do not write `import` statements in files ending with the `.ch` extension. Import statements are only valid in `chemical.mod` and `build.lab` files. Inside `.ch` files you can still bring type names into scope with `using`, for example `using std::string;`.

## 3. Building and Running

```bash
chemical chemical.mod -o hello.exe
./hello.exe
```

## 4. Multiple modules

Use this in a `chemical.mod` file to import a module that exists locally:

```ini
import "./my_mod"
```

The `./` prefix tells the compiler that this is a path relative to the current directory, not a remote package. The compiler looks for a `chemical.mod` (or `build.lab`) file inside `my_mod/` and builds that module too.

---
