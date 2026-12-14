# KREAP Business OS 2.0

Website marketing KREAP + customer workspace + staff accounting workspace + investor read-only/simulation workspace.

## Files
- `index.html` — storefront, catalog, product pages and shell.
- `kreap-os.js` — original business workspace prototype.
- `kreap-upgrade.js` — accounting ledger, balanced double-entry posting, trial balance, statements, financial ratios, BEP calculator, investor analytics/simulation and supplied product-photo mapping.
- `kreap-os.css` — workspace styling.
- `supabase-schema.sql` — Supabase schema starter with deny-by-default RLS and safe role-grant notes.
- `assets/` — user-supplied product photos mapped only to matching catalog product types.

## Deploy to Vercel
1. Extract this ZIP into a GitHub repository root.
2. Commit and push.
3. Import repository in Vercel. Choose **Other**, leave build command empty, output directory `.`.
4. Redeploy after each update.

## Important status: demo vs production
This version is a richer functional browser demo. It stores sample workspace data in `localStorage`, so data is per browser/device and is not a secure shared database. The login form is not real authentication. The role selector is only for preview; never grant staff/admin/investor privileges from a public signup form.

### Required before real operations
- **Supabase:** create project, run `supabase-schema.sql`, configure Supabase Auth, add trusted server/Edge Functions, complete role provisioning and review RLS. Do not expose service-role keys in HTML/JS.
- **Payment:** obtain a merchant account and connect Midtrans or Xendit using a server-side payment-intent endpoint and verified webhook. The current QR is not a payable QRIS.
- **Accounting:** this demo supports balanced manual journals, posted ledger, trial-balance view, basic income statement/position summary and ratios. It is not yet a compliant full accounting package: opening balances, period close, adjusting/reversing entries, depreciation, inventory valuation/COGS automation, cash-flow classification, tax, audit trail and accountant review must be implemented.
- **Orders/inventory:** real order creation, stock reservation/reduction, refund and payment reconciliation must be atomic backend operations. Browser storage is not authoritative stock.
- **Investor:** current module is read-only demo analytics plus a mathematical ownership simulation. It does not issue/sell shares or provide a regulated investment recommendation. Actual fundraising/equity transactions require legal structure, disclosures, valuation governance and applicable regulatory compliance.

## Demo use
Open `index.html` in a modern browser or deploy to Vercel. Do not enter real passwords or real customer/financial data into the demo.
