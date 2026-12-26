# Supabase Security — Shubh Vivah Studio

## Tables
- `public.profiles`: RLS enabled; users read their own profile; Admin can inspect profiles; customers cannot promote themselves to Admin.
- `public.invitations`: RLS enabled; authenticated customers read/update rows where `user_id = auth.uid()`; Admin uses `private.is_admin()`.
- `public.orders`: RLS enabled; customer SELECT is scoped to customer ownership; Admin can inspect all orders. Payment state is changed by server-side Edge Functions, not browser-side UPDATE.

## Guest invitation access
The broad `Public read invitations` policy was removed from the live database on 26 Dec 2026.

Guest pages use `public.get_public_invitation(p_id)`. The existing function:
1. accepts one invitation ID,
2. sets transaction-local `svs.public_invitation_id`,
3. reads only the matching row under the `Public guest invitation by exact id` RLS policy,
4. returns only that invitation's JSON data.

The guest pages for Card-01, Card-02, and Card-03 now call this RPC rather than selecting the invitations table directly. Anonymous direct table reads without the RPC must return zero rows.

## Admin helper
`private.is_admin()` is in the non-exposed `private` schema. Admin role is stored in `public.profiles.role`. Do not trust user-editable auth metadata for authorization.

## Razorpay functions
- `create-razorpay-order`: authenticated request, server-side amount/package validation, server-side order creation, local order row saved as unpaid.
- `verify-razorpay-payment`: authenticated request, signature verification, Razorpay order/payment status lookup, exact amount/currency/order matching, only captured payments are marked paid.
- `bright-action` and `verify-payment`: legacy endpoints intentionally return HTTP 410 and must not be used for checkout.

Secrets `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` belong only in Supabase Edge Function Secrets. Never add secrets to GitHub.

## Known security follow-up
Supabase Security Advisor reports leaked-password protection is disabled. Enable it in Supabase Authentication → Settings → Password Security.

## Verification still required
A real customer account is needed to test customer-vs-customer isolation end-to-end. Admin profile exists, but that is not a substitute for a customer test. Razorpay Test Mode and Android MP4 export also need real browser/device tests.
