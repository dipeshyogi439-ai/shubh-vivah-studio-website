# Shubh Vivah Studio — Audit Status (26 Dec 2026)

## Verified and fixed in this pass
- Removed broad `Public read invitations` SELECT policy from live Supabase.
- Preserved the existing exact-ID guest RPC and exact-ID RLS policy.
- Updated Card-01, Card-02, and Card-03 guest pages to call `get_public_invitation` instead of selecting the invitations table directly.
- Archived all four deployed Edge Function source files under `supabase/functions/`.
- Added `SUPABASE_GUEST_INVITATION_RPC_MIGRATION.sql` to record the applied policy change.
- Updated repository README and added deployment/security notes.

## Live Supabase observations
- Project status: ACTIVE_HEALTHY.
- RLS enabled on profiles, invitations, orders.
- One existing profile with Admin role.
- Six invitation rows, all currently associated with an owner.
- Four Edge Functions are active and JWT verification is enabled. Two current Razorpay functions; two legacy endpoints return 410.
- Supabase Security Advisor: leaked-password protection disabled. No other current security issue returned in the security check.
- Performance Advisor previously reported multiple permissive invitation SELECT policies; removing the broad policy should clear that particular duplicate-policy finding, but a fresh full advisor check is still required.

## Not yet proven by a live user/device transaction
1. Customer account signup, email confirmation, login and logout.
2. Customer A cannot read/update Customer B's invitations or read Customer B's orders.
3. Admin can read all customer invitations and orders.
4. All three guest links load a saved invitation and do not reveal table-wide records.
5. Razorpay Test Mode order creation and successful captured payment.
6. Razorpay cancellation/failure never marks an order paid.
7. Owner Android Chrome MP4 export and downloaded file playback.
8. GitHub Pages cache/deployment propagation on the user's handset.

## Explicitly not claimed
- Razorpay Live Mode is not activated or tested.
- Android MP4 download has not been physically tested on the user's phone.
- Customer isolation cannot be fully demonstrated until a separate customer test account is used.
- Leaked-password protection has not been enabled.


## Additional audit findings
- Homepage package CTAs are WhatsApp enquiry links, not a Razorpay checkout. This is intentional until a verified merchant/Test Mode setup is available.
- Card-01 and Card-02 new invitation IDs were upgraded to UUID-based random identifiers. Card-03 already generates random IDs. Existing invitation IDs and links were not changed.
- The GitHub repository has three current internal guides under `docs/`: deployment (Hindi), Supabase security, and project audit status. The historical ZIP's original internal documents were not all recoverable by exact original filename; the current docs are updated replacements, not a claim that every old document was restored byte-for-byte.
- GitHub Pages live rendering could not be independently fetched in this audit environment. Repository commits and source files were verified; browser-side propagation remains to be checked on the user's device.
