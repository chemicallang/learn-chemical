# Strings & Views

Chemical provides two primary string types in the `std` namespace: `string` (owning, growable) and `string_view` (non-owning reference). A third type, `str`, is a borrowed view that is guaranteed to contain valid UTF-8.

## `std::string`

`std::string` is a UTF-8 string implementation that uses **short string optimization (SSO)**.

### Internal States
A string can be in one of three states:
1. **Constant**: Points at a literal (e.g. `"hello"`) without copying.
2. **SSO**: Short strings (up to 15 characters) are stored directly inside the struct.
3. **Heap**: Larger strings are allocated on the heap.

### Construction
```ch
import std

var s1 = std::string("Literal")    // constant state initially
var s2 = std::string('a')          // SSO state
var view = std::string_view("hello")
var s3 = std::string(view)         // copies data from a view
```

### Manipulation API

#### Appending Characters

```ch
var s = std::string("Hello")
s.append('!')  // "Hello!"
s.append('!')  // "Hello!!"
```

#### Appending Views and Strings

```ch
var s = std::string("Hello")
var tail = std::string("!!!")
s.append_view(" World")                 // from a literal
s.append_view(std::string_view("!!!"))  // from a string_view
s.append_string(&tail)                 // from another string
```

> [!IMPORTANT]
> Chemical does NOT support string concatenation with `+`. Always use `append`, `append_view` or `append_string` instead.

```ch
var s = std::string("Hello")
s.append_view(" World")
```

#### Appending Numbers

```ch
var s = std::string("Value: ")
s.append_integer(42)        // "Value: 42"
s.append_uinteger(100u)     // "Value: 42100"
```

#### Appending Floating Point

```ch
var s = std::string("Pi: ")
s.append_double(3.14159, 2)  // "Pi: 3.14" (2 decimal places)
s.append_float(3.14f, 1)     // "3.1"
```

#### Other Mutations

- `clear()`: Resets the string to empty.
- `erase(start, len)`: Removes a range of characters.
- `reserve(capacity)`: Pre-allocates memory.
- `resize(len)`: Changes the length.
- `set(index, char)`: Modifies a character at a specific index.

```ch
var s = std::string("Hello World")
s.erase(5, 6)   // "Hello"
s.set(0, 'J')   // "Jello"
s.clear()       // ""
```

### Inspection

- `size()`: Current length.
- `empty()`: `true` when the length is zero.
- `find(needle) : Option<size_t>`: Position of the first match, or `None`.
- `find_last(needle) : Option<size_t>`: Position of the last match.
- `find_or_npos(needle) : size_t`: The raw position, `std::NPOS` when absent.
- `contains(needle)`, `starts_with(needle)`, `ends_with(needle)`: Boolean checks.
- `trim()`: A `string_view` with surrounding whitespace removed.
- `split(delim) : std::vector<std::string>`: Owned pieces.
- `c_str()`: A null-terminated `*char` pointer.
- `data()`: The raw buffer.
- `to_view()`: A `string_view` over this string.
- `as_bytes()`: A `&[u8]` view.
- `to_i64()`, `to_u64()`, `to_double()`, ...: Parsing returning `Result<T, string_view>`.

```ch
var s = std::string("Hello World")
var world = s.find("World")
println(`size=${s.size()} empty=${s.empty()} found=${world.is_some()}`)
println(`contains=${s.contains("Hello")} ends=${s.ends_with("World")}`)
```

---

## `std::string_view`

A `string_view` is a lightweight object that points at an existing character buffer. It does not own the memory. Literals convert to it implicitly, which makes it the preferred parameter type for read-only text.

### Implicit Construction

```ch
func process(name : std::string_view) {
    println(`Processing ${name}`)
}

public func main() {
    process("Alice")  // implicit conversion works
}
```

### Key Functions

- `subview(start, end)`: Returns a view of `[start, end)`.
- `skip(count)`: Returns a view starting after the first `count` characters.
- `data()`: Returns the raw `*char` pointer.
- `size()`: Returns the length.
- `empty()`: `true` when the length is zero.
- `trim()`, `split(delim)`, `starts_with(view)`, `ends_with(view)`, `contains(view)`.
- `to_string()`: Copies into an owned `std::string`.
- `to_i64()`, `to_u64()`, `to_double()`, ...: Parsing into `Result`.

```ch
var view = std::string_view("Hello World")
var hello = view.subview(0, 5)    // "Hello"
var world = view.skip(6)          // "World"
println(`hello=${hello} world=${world} size=${view.size()}`)
```

### Comparison

Use `equals`, which takes a reference to another view:

```ch
var a = std::string_view("hello")
var b = std::string_view("hello")
var c = std::string_view("world")

println(`eq=${a.equals(&b)} neq=${a.equals(&c)}`)
```

> [!CAUTION]
> Always ensure the underlying data for a `string_view` outlives the view itself.

---

## Character Strings (`*char`)

Raw character pointers work like C strings:

```ch
var str = "hello"
println(`first=${str[0]} last=${str[4]}`)
```

### Multiline Strings

Use triple quotes for multiline strings:

```ch
var multi = """First line
Second line
Third line"""
```

### String Arrays

```ch
var str : []char = "hello"
var str2 : [10]char = "hello"  // fixed size, zero padded
```

### Escape Characters

```ch
var escaped = "\n\t\"\\'"
// newline, tab, double quote, backslash, single quote
```
