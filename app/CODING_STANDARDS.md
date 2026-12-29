# Coding Standards

Project-specific choices only. Where this file is silent, follow standard strict TypeScript and React practice.

## TypeScript

- Give every exported function and component an explicit return type.
- Check object literals with `satisfies` rather than `as`.

## React components

- Order the body: hooks → derived variables → effects → handlers → JSX.
- Split a component when it passes 200 lines, or when it both fetches data and renders UI. The container fetches; the presentational component takes props.
- At more than 4 boolean props, refactor to a variant enum or to compound components (`<Card><Card.Header/></Card>`).

## Reuse by layer

| Layer | Examples | Build for reuse? |
| --- | --- | --- |
| Atoms | Button, Input, Badge | Yes |
| Molecules | SearchBar, Form, Modal | Yes |
| Organisms | UserCard, ProductList | Only once a second consumer exists |
| Pages | Dashboard, CheckoutPage | No, keep simple and local |

Reusable components extend the native element's attributes (e.g. `React.ButtonHTMLAttributes<HTMLButtonElement>`), spread the rest onto it, and merge the caller's `className` with their own.

## Backend

- Organise by domain, with each domain layered `types/` → `services/` → `handlers/` → `routes/`. Business logic lives in services.
- Signal failures with typed error classes.

## Tooling

- Frontend and backend share one Prettier config and one ESLint config (`typescript-eslint`, `react-hooks`, `jsx-a11y`).
- Unit and component tests: Vitest + React Testing Library. E2E: Playwright. Component docs and visual QA: Storybook.
