# The backend is a separate Fastify API

The React frontend calls a separate Fastify API, and only the API talks to Postgres. React Router could have served both the pages and the data with less code. We chose the split because building and practising a separate frontend and backend is one of the aims of this project, and it keeps clear what runs in the browser and what runs on the server.

## Considered Options

- **React Router for everything:** no separate API, no TanStack Query, and less code per feature. It was the recommended choice for one website with up to 6 Users.
- **Express:** the most familiar Node server, but request checking would have to be added.
- **Hono:** small, and can share route types with the frontend, but its version 5 was very new.

## Consequences

- Each feature needs an API route, a shared description of its data, and frontend code that calls it.
- React Router is used only to move between pages. Its own data loading is not used, so there is one way to load data.
- Both halves stay in one project. At home, Fastify also serves the built frontend, so there is one app container and one web address.
- Business rules live in services, so the layer above them could be replaced without rewriting them.
