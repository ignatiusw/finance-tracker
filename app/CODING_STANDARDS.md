# Coding Standards

Project-specific choices only. Where this file is silent, follow standard strict TypeScript and React practice.

## Layout

- `client/` is the React app, `server/` is the Fastify API, and `shared/` holds the Zod schemas both use. All three are one project.
- `client/` never imports from `server/`, and `shared/` imports from neither. Lint enforces this.

## TypeScript

- Give every exported function and component an explicit return type.
- Check object literals with `satisfies` rather than `as`.

## React components

- Order the body: hooks → derived variables → effects → handlers → JSX.
- Split a component when it passes 200 lines, or when it both fetches data and renders UI. The container fetches; the presentational component takes props.
- At more than 4 boolean props, refactor to a variant enum or to compound components (`<Card><Card.Header/></Card>`).
- Load and change data with TanStack Query. React Router only moves between pages: do not use its `loader` or `action`.
- Build on shadcn/ui components and style with Tailwind CSS.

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
- Describe every request and response with a Zod schema in `shared/`.

## Database

- Query through Kysely. Generate its table types from the migrated database with `kysely-codegen`; never edit them by hand.
- Write migrations as SQL files, run by `node-pg-migrate`.

## Money

- Store amounts as `numeric(14,2)`, never as Postgres `money` or a floating-point type.
- Carry amounts through code as decimal strings such as `"12.50"`, never as a JavaScript `number`. Do sums in Postgres.
- Amount inputs accept only digits and one decimal point, with at most 2 decimal places. A typed balance may also be negative. The server refuses anything else rather than rounding it.

## Tooling

- Frontend and backend share one Prettier config and one Oxlint config, with type-aware linting and the `typescript`, `react` and `jsx-a11y` plugins on.
- Use TypeScript 7 only.
- Unit and component tests: Vitest + React Testing Library. E2E: Playwright. Component docs and visual QA: Storybook.
