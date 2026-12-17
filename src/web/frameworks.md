# Components & Frameworks

Chemical ships its own component model, `#universal`: components that render to static HTML on the server and hydrate in the browser. It is inspired by React and Solid, but it is **not** React, Preact or Solid — the old bridges to those frameworks were removed.

## Configuring Dependencies

Import the universal plugin in your `chemical.mod`:

```ch
# chemical.mod
application my_app
source "src"

import std
import page
import html_cbi
import css_cbi
import universal_cbi
```

## Defining a Component

Components are defined at the **top level** of your file (outside any function). A `#universal` body is JSX-like:

- `{ ... }` contains JavaScript/JSX expressions.
- `${ ... }` contains server-side Chemical values.

```ch
#universal Counter(props) {
    state count = 0
    return <div>
        <p>Count: {count}</p>
        <button onClick={() => { count = count + 1 }}>Increment</button>
    </div>
}
```

`state` creates a reactive signal: reading it in JSX subscribes, assigning to it re-renders.

## Typed Props

Declare the prop surface with a struct. Declared fields are checked at every call site:

```ch
public struct GreetingProps {
    var name : std::string_view
}

#universal Greeting(props : GreetingProps) {
    return <h1>Hello, {props.name}!</h1>
}
```

Every declared field is required by default. Give it a default (`var count : int = 0`) or mark it `@optional` if it may be omitted. Implicit props such as `children`, `class` and `on*` event handlers are always allowed.

## Mounting Components

To include a component in your page, mount it with `<Component />` syntax inside a **local** `#html` block:

```ch
public func build_page(page : &mut HtmlPage) {
    page.defaultUniversalSetup() // installs the hydration runtime

    #html {
        <div id="content">
            <h1>My Interactive App</h1>
            <Counter />
            <Greeting name="Alice" />
        </div>
    }
}
```

### The Hydration Model

When a component is mounted:

1. **SSR**: the component's server function writes static HTML into the page.
2. **Code injection**: the component's JavaScript definition is added to the page's script bundle (once per page).
3. **Hydration**: on the client, the runtime attaches the interactive logic to the server-rendered DOM.

> [!IMPORTANT]
> If a component is defined but never used via a `<Component />` tag, its JavaScript is **not** included in the bundle.

## Component-scoped Styling

Inside a `#universal` body, a `style { ... }` block evaluates to a generated class name:

```ch
#universal Badge(props) {
    var badge = style {
        color: red;
        display: inline-flex;
        &:hover { color: blue; }
    }
    return <span class={badge}>{props.children}</span>
}
```

## Differences from React and Solid

- There is no virtual DOM diffing library to configure: the runtime is built in.
- Props come from Chemical structs, and server values are written `${ ... }`.
- Hooks (`useState`, `useEffect`, `useContext`, `useRef`, `createPortal`, ...) exist, but only the ones implemented by the Chemical runtime.
- Hydration is positional by default, with keyed reconciliation for lists.

---
