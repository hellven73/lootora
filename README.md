# Lootora V4

A live database-backed gaming community catalogue. Public submissions are collection showcases, achievements and item guides — not off-platform game transactions. Credits are recognition only: no purchases, transfers, prizes, redemption or cash value. Public preset replies are intentionally limited; no private DMs or contacts.

## Deployment
The frontend is configured with PixelFlow's **publishable** Supabase key, not a service-role key. Host index.html, app.js, styles.css and assets/ together. The migration is already applied to PixelFlow; **do not apply it again**. All eleven tables are Lootora-prefixed and existing PixelFlow tables were not modified. Lootora does not create accounts. Existing Pixel accounts sign in directly using email and password; shared authentication settings remain unchanged. Guests can browse the catalogue and approved posts.

## Owner setup
The designated verified Pixel account has been assigned owner, moderator and member roles in the Lootora database. Sign in using that existing account to access the Owner and Moderation screens. Other users can join Lootora after signing in, but cannot grant themselves roles.

## Tests
Database tests completed on the live project using temporary identities inside a rolled-back transaction. Verified 10 catalogue games, 11 RLS-protected tables, two Realtime publications, non-owner grant denial, no self-elevation, owner credit grant and revocation, overdraft rejection, audit insertion, pending-post visibility, moderator approval and anonymous published visibility. Confirmed all temporary identities, posts, audit and credit entries rolled back to zero. Supabase security advisor showed no Lootora-specific findings.
Run node test.js to test mocked frontend render state and RPC dispatch. Live permission tests were repeated using the designated verified owner and a temporary recipient, then rolled back. The frontend test also covers existing-account sign-in dispatch and absence of registration. Actual password sign-in must be performed by the account holder. No fake content is seeded.
