# Shubh Vivah Studio — project and security status

This repository contains the showroom homepage, three invitation cards and editors, guest pages, customer portal, admin workspace, Owner Video Studio, Supabase SQL references, and Edge Function source.

## Live Supabase status — 26 Dec 2026
- Project `shubh-vivah-studio` is active and reachable.
- `profiles`, `invitations`, and `orders` tables exist with RLS enabled.
- Customer invitation SELECT/UPDATE is restricted to the signed-in owner's `user_id`; Admin access uses the private `private.is_admin()` helper.
- The broad `Public read invitations` policy has been removed.
- Guest cards now call `public.get_public_invitation(p_id)`. That RPC sets the transaction-local invitation ID; the remaining anon SELECT policy permits only the exact requested ID.
- Authenticated users can read their own invitations; Admin can read all invitations.
- `orders` SELECT is restricted to the matching customer or Admin. Browser-side payment updates are not enabled.
- `create-razorpay-order` and `verify-razorpay-payment` are active with JWT verification enabled.
- The older `bright-action` and `verify-payment` endpoints are legacy 410 responses; their source is archived here too.
- The sole existing profile is the verified Admin profile. Admin RLS was tested and can see all 6 invitations; a separate customer-account isolation test still needs a customer test account.
- Supabase security advisor's remaining warning: leaked-password protection is disabled.
- New Card-01 and Card-02 invitations now use UUID-based IDs; Card-03 already used a random ID. Existing guest IDs/links were preserved.

## Website and packages
- Essential ₹299, Premium ₹499, and Luxury ₹899 are package tiers usable with any of the three card designs.
- WhatsApp support is configured in `config.js`.
- Browser files contain only the Supabase publishable key. Never put a Razorpay secret or service-role key in the website.

## Edge Function source archive
- `supabase/functions/create-razorpay-order/index.ts`
- `supabase/functions/verify-razorpay-payment/index.ts`
- `supabase/functions/bright-action/index.ts` (legacy disabled endpoint)
- `supabase/functions/verify-payment/index.ts` (legacy disabled endpoint)

The two Razorpay functions are deployed and their source is now versioned in GitHub. Do not redeploy them unless the source is deliberately changed.

## SQL references
- `SUPABASE_PAYMENT_MIGRATION.sql`
- `SUPABASE_PROFILE_SECURITY_MIGRATION.sql`
- `SUPABASE_PRIVATE_ADMIN_HELPER_MIGRATION.sql`
- `SUPABASE_INVITATION_SECURITY_MIGRATION.sql`
- `SUPABASE_GUEST_INVITATION_RPC_MIGRATION.sql`

The guest RPC migration file records the live change that removed broad anonymous table reads. The function itself already existed in Supabase and was inspected before preserving its existing return contract.

## Still requires real-world testing
1. Sign up and log in with a separate customer account; verify that it can only read/update its own invitations and read its own orders.
2. Confirm Admin can see all customer invitations and orders.
3. Open a guest URL for each card and verify it renders the saved invitation; verify an invalid ID returns no private record.
4. Complete a Razorpay Test Mode checkout and confirm only a captured, signature-verified payment marks an order paid. Live checkout is not confirmed.
5. Test MP4 export on the owner's Android Chrome device. Browser/device WebCodecs support is required; source code presence is not proof of a successful device export.
6. Enable Supabase leaked-password protection before launch.

Do not claim any of these manual browser/payment/device tests are complete until actually performed.
