# shubh-vivah-studio-website
Premium Digital Wedding Invitation Website
# Shubh Vivah Studio — secure project bundle

This bundle preserves the showroom homepage, all three invitation cards and separate editors, guest pages, customer portal, admin page, video studio page, and supplied image assets.

## Live Supabase status (25 Dec 2026)
- Project `shubh-vivah-studio` is active.
- Public invitation guest viewing remains enabled; anonymous invitation INSERT/UPDATE is blocked.
- Authenticated invitation writes require the signed-in owner or admin.
- Customer order INSERT and browser payment-status writes are blocked; the two Razorpay Edge Functions handle order creation and payment verification.
- `create-razorpay-order` and `verify-razorpay-payment` are ACTIVE with JWT verification enabled.
- All six formerly ownerless legacy invitations are now assigned to the sole owner/admin account. No invitation rows were deleted.
- The sole existing owner account has `profiles.role = 'admin'`.
- Customer profile policies now prevent self-promotion to admin. The admin helper runs from the `private` schema; the exposed `public.is_admin()` RPC is no longer executable by authenticated users.
- Supabase security advisor's remaining warning: Auth leaked-password protection is disabled.

## Website and packages
- Essential ₹299, Premium ₹499 and Luxury ₹899 are package tiers usable with any of the three card designs.
- WhatsApp support: +91 9797314428.
- `config.js` contains only the Supabase URL, public publishable key, function names and WhatsApp number. Never put a Razorpay secret or service-role key in browser files.

## Razorpay status
- Both server-side functions are active and JWT-protected.
- Razorpay secrets remain in Supabase Edge Function Secrets and cannot be read back.
- **Authenticated Razorpay Test Mode browser checkout has not yet been completed.**
- Keep Live Mode disabled until a real Test Mode checkout succeeds and the order row becomes `payment_status = 'paid'` only after server-side signature and captured-status verification.

## SQL files
- `supabase_setup.sql`: safe baseline reference; contains no customer order-insert policy.
- `SUPABASE_PAYMENT_MIGRATION.sql`: additive payment/order compatibility columns.
- `SUPABASE_PROFILE_SECURITY_MIGRATION.sql`: closes customer self-promotion paths.
- `SUPABASE_PRIVATE_ADMIN_HELPER_MIGRATION.sql`: moves admin policy helper out of public RPC and updates RLS policies.
- `SUPABASE_INVITATION_SECURITY_MIGRATION.sql`: invitation ownership and guest-link access policy reference.

Do not run old or superseded SQL snippets from earlier project archives. The live Supabase state described above has already been applied and verified.

## Important limitations
- This bundle does not itself publish changes to GitHub Pages. Upload its contents to the existing repository only after keeping the current repository backup.
- The authenticated browser checkout test needs the owner’s existing signed-in browser session. Do not share passwords, OTPs, Razorpay secrets, or service-role keys in chat.
- Enable leaked-password protection in Supabase Authentication → Settings → Password Security before launch.
- 
