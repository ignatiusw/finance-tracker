# Tailscale is the only sign-in

Users reach the home server only through Tailscale, even at home, and the app has no login of its own. Tailscale Serve tells the app the visitor's login name, and the app lets in only Users the Super Admin has added. This keeps the app off the public internet and leaves us no passwords to store or reset. The home setup was tested this way with made-up data.

## Considered Options

- **Cloudflare Tunnel:** needs no app on phones, but probably needs a domain, and Cloudflare could see the traffic.
- **A second login in the app:** would protect an unlocked or borrowed device, but adds password resets and upkeep, and slows down quick entry.
- **Direct access on the home network:** would work without Tailscale at home, but the app could not tell who is visiting.

## Consequences

- The app must listen only on the server itself. Otherwise a visitor could go around Tailscale and claim to be any User.
- Other software on the server may still be able to do that, so only trusted software goes on it.
- Whoever is using a person's unlocked device counts as that person.
- Every device needs Tailscale on, and the app may not open during an internet outage, even at home.
- Each User has a permanent UUID. The Tailscale login name is only an editable detail used to find them.
- Tailscale identifies every request from a signed-in device, so the app must refuse changes sent from other websites.
- Tailscale's free plan allows 6 people. A seventh means a paid plan or revisiting this decision.
