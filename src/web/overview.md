# Web Development Overview

Chemical takes a unique plugin approach to web development. It acts as a bridge between high-performance systems code and modern web frontends.

## Compiler Plugins

The compiler allows hooking into its lexing, parsing and code generation phases using compiler plugins.

Instead of treating HTML or JS as strings, Chemical understands them at compile time using compiler plugins. Each block macro (`#html`, `#css`, `#js`, `#md`, `#universal`) is provided by a plugin library that you import in your `chemical.mod`.

## The Astro-like Model

Chemical operates similarly to the [Astro framework](https://astro.build/):
1.  **Static by Default**: Most of your page is generated as static HTML for maximum speed.
2.  **Interactive Islands**: You can "hydrate" specific components using Chemical's own `#universal` components only where interaction is needed.
3.  **Single File Synergy**: You write your logic, styles, and structure in the same `.ch` files.

> [!NOTE]
> `#universal` is Chemical's only component model. The old React, Preact and Solid bridges were removed.

## The `HtmlPage` Struct

The core of web building in Chemical is the `HtmlPage` struct (found in the `page` module). It stores the state of a single web page as separate buffers for the head, body HTML, CSS and JavaScript.

```ch
func create_my_site() {
    var page = HtmlPage()
    page.defaultPrepare() // sets viewport, charset, etc.
    page.appendTitle("My Chemical App")

    #html {
        <p>Hello from Chemical!</p>
    }

    page.writeToDirectory("out", "index") // generates out/index.html, index.css, etc.
}

public func main() : int {
    create_my_site()
    return 0
}
```

> [!IMPORTANT]
> The `#html`, `#css`, `#js` and `#md` macros look for a local variable literally named `page` of type `HtmlPage` (or `&mut HtmlPage`). Name it `page`, not `p`.

## Available Macros

Macros in Chemical are categorized by their placement and scope.

### Top-Level Macros (File Scope)
These define reusable components and must be at the top level of a `.ch` file, outside any function.
- **`#universal Name(props) { ... }`**: Define an SSR + hydration component (state, events, JSX).
- **`#styled Name("div") { ... }`**: Define a styled, SSR-only component.

### Local Macros (Function Scope)
These generate content dynamically inside functions. They require a `page` variable in the local scope.
- **`#html { ... }`**: Static HTML with `{value}` interpolation and `@{ ... }` Chemical escapes.
- **`#css { ... }`**: Styling. Returns a generated class name in value position, or emits a global stylesheet in statement position.
- **`#globalcss { ... }`**: App-wide global CSS (prefers a shared asset bundle when one is attached).
- **`#js { ... }`**: Client-side JavaScript for the current page.
- **`#globaljs { ... }`**: Page-independent JavaScript.
- **`#md` ... `#endmd`**: Embed Markdown, converted to HTML.

> [!IMPORTANT]
> To use these macros, import the corresponding module in your `chemical.mod` (e.g. `import html_cbi`, `import universal_cbi`).

---
