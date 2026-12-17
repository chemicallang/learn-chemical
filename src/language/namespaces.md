# Namespaces

Namespaces prevent name collisions by grouping related types and functions.

### Declaring a Namespace

```ch
namespace Math {
    public func add(a : int, b : int) : int { return a + b }
}
```

### Accessing Symbols

Use the `::` operator to access members of a namespace.

```ch
namespace Math {
    public func add(a : int, b : int) : int { return a + b }
}

public func main() : int {
    var result = Math::add(5, 5)
    println(`${result}`)  // 10
    return 0
}
```

Namespaces can be nested; qualify each level with `::`:

```ch
namespace Outer {
    namespace Inner {
        public func f() : int { return 3 }
    }
}

public func main() : int {
    var value = Outer::Inner::f()
    println(`${value}`)  // 3
    return 0
}
```

### Extending Namespaces

You can open the same namespace in multiple files or blocks to add more functionality.

```ch
public namespace Math {
    public func add(a : int, b : int) : int { return a + b }
}

public namespace Math {
    public func sub(a : int, b : int) : int { return a - b }
}
```

The access specifier rules are:

- A namespace is `internal` by default: its contents are only visible inside the same module.
- To expose a namespace (and its members) to other modules, mark it `public`.
- You cannot reduce the visibility of an existing namespace. Re-opening a `public` namespace as `internal` is an error: `access specifier of this namespace must be at least 'public' to match previous`. Going the other way (opening an `internal` namespace and later re-opening it as `public`) is allowed.

```ch
namespace InternalFirst {}
public namespace InternalFirst {}  // OK: visibility increased
```

## The using Keyword

Tired of typing `Math::`? Use `using` to bring symbols into the current scope.

- **Single symbol**: `using Math::add;`
- **Entire namespace**: `using namespace Math;`

The trailing semicolon is optional.

```ch
namespace Math {
    public func add(a : int, b : int) : int { return a + b }
}

using namespace Math

public func main() : int {
    var result = add(10, 10)  // No Math:: needed!
    println(`${result}`)     // 20
    return 0
}
```
