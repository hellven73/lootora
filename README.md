# Lootora V4

A live database-backed gaming community catalogue. Public submissions are collection showcases, achievements and item guides — not off-platform game transactions. Credits are recognition only: no purchases, transfers, prizes, redemption or cash value. Public preset replies are intentionally limited; no private DMs or contacts.

## Deployment
The frontend is configured with PixelFlow's **publishable** Supabase key, not a service-role key. Host index.html, app.js, styles.css and assets/ together. The migration is already applied to PixelFlow; **do not apply it again**. All eleven tables are Lootora-prefixed and existing PixelFlow tables were not modified. Email confirmation uses the shared project's auth settings; the deployment URL may have to be added to allowed redirect URLs without altering existing entries.

## Owner setup
Sign in to Lootora using a shared Pixel account or register and confirm an email. In Account, choose Join Lootora. The account screen then displays your Lootora account UUID. The project administrator must verify and assign the actual owner's membership to the owner and moderator roles. Users cannot grant themselves either role.

## Tests
Database tests completed on the live project using temporary identities inside a rolled-back transaction. Verified 10 catalogue games, 11 RLS-protected tables, two Realtime publications, non-owner grant denial, no self-elevation, owner credit grant and revocation, overdraft rejection, audit insertion, pending-post visibility, moderator approval and anonymous published visibility. Confirmed all temporary identities, posts, audit and credit entries rolled back to zero. Supabase security advisor showed no Lootora-specific findings.
Run node test.js to test mocked frontend render state and RPC dispatch. Actual email/password sign-in, end-to-end browser-to-database and public GitHub Pages verification remain pending until the site is deployed. No fake content is seeded.
