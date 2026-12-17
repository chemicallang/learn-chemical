# HTML, CSS & JavaScript

The basic building blocks of any website are handled in Chemical using dedicated CBI blocks.

## Static HTML with `#html`

The `#html` block lets you write standard HTML. Anything inside this block is compiled into static strings that are appended to your `HtmlPage`.

### Value Interpolation

Embed Chemical values with `{expr}`:

- `{expr}` inserts a value, **HTML-escaped** (safe for user data).
- `{!expr}` inserts a value **raw**, for markup you already trust.
- `@(expr)` is the raw form (the same splice as `{!expr}`), useful inside `<pre>` where a bare `{` is literal text.
- `@{ ... }` escapes from HTML mode back to Chemical **statements** (loops, `if`, declarations).

```ch
public func welcome(page : &mut HtmlPage, user_name : *char) {
    #html {
        <div class="welcome">
            <h1>Welcome, {user_name}!</h1>
            <p>This is a static HTML block.</p>
        </div>
    }
}
```

A loop over data uses an `@{ ... }` escape with a nested `#html` block:

```ch
public func render_list(page : &mut HtmlPage) {
    var items = std::vector<int>()
    items.push(10)
    items.push(20)

    #html {
        <ul>
            @{for(var item in items) {
                #html {
                    <li>{item}</li>
                }
            }}
        </ul>
    }
}
```

> [!IMPORTANT]
> You cannot split one element across two `#html` blocks. Open and close it in the same block, and put Chemical logic in `@{ ... }`.

## Styling with `#css`

The `#css` block handles your styles. In **value position** it generates a class name and appends the rules to the page's CSS. **It returns the generated class name as `*char`**, which you pass to elements.

```ch
public func render_styled_div(page : &mut HtmlPage) {
    var my_class = #css {
        background: #f0f0f0;
        padding: 20px;
        border-radius: 8px;
    }

    #html {
        <div class={my_class}>
            Styled with Chemical CSS!
        </div>
    }
}
```

In **statement position** (on its own line) there is no element to receive the class, so the block becomes a global stylesheet:

```ch
public func page_styles(page : &mut HtmlPage) {
    #css {
        body { margin: 0; }
    }

    #globalcss {
        .app-header { position: fixed; top: 0; }
    }
}
```

`#globalcss` is app-wide CSS and is written to a shared asset bundle when one is attached. Use it for themes and resets; use `#css` for the current page.

CSS values can embed Chemical expressions with `{expr}`:

```ch
var gap = "8px"
#css {
    padding : {gap};
}
```

## Client-side Logic with `#js`

Use `#js` to write code that runs in the visitor's browser. Its output is written to a script loaded at the end of the body.

```ch
public func add_scripts(page : &mut HtmlPage) {
    #js {
        console.log("Hello from the client browser!");

        function showAlert() {
            alert("You clicked the button!");
        }
    }

    #html {
        <button onclick="showAlert()">Click Me</button>
    }
}
```

`${expr}` embeds a Chemical value into JavaScript. It is only recognized outside JavaScript string literals, and the value is spliced in verbatim, so it must already be valid JavaScript where it lands:

```ch
var count = 3
var quoted_name = "\"Alice\""
#js {
    var n = ${count};          // becomes var n = 3;
    var who = ${quoted_name};  // becomes var who = "Alice";
    var literal = "${count}";  // stays "${count}": no interpolation inside quotes
}
```

Chemical adds no quotes of its own: a string value must carry its own JS quotes (or be a number).

`#globaljs` is the page-independent variant, emitted once per source location into the shared bundle when one is attached.

## How it works under the hood

When you use these **local macros**, they don't just return text. They call methods on the `page` instance:
- `#html` writes static markup through `page.append_html_raw(...)`; `{expr}` goes through the escaped text sinks (`page.append_text_*`), while `{!expr}` and `@(expr)` use the raw HTML sinks (`page.append_html_*`)
- `#css` calls `page.append_css(...)` and generates a class (in value position)
- `#js` calls `page.append_js(...)`

This is why these macros must be inside a function where a variable named `page` is available.

> [!NOTE]
> `#html` accepts `std::string` and `std::string_view` values directly. `#css`, `#js` and `#md` splice values as `*char`, so pass a `*char` there: a string literal, or `.data()` of a `std::string`. A `std::string` handed to those three still compiles, but it writes the struct's bytes instead of the text.

---
