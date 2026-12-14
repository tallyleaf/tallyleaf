# Changelog

Newest first.

## 2.15.1

- Fixed: a discounted invoice took the discount off twice, so its total came out too low (for 10% off, 81% of the subtotal instead of 90%). The total is now the subtotal less the discount. Totals are worked out when shown, so existing invoices show the right figure straight away, but discounted invoices sent or paid since 2.15.0 went to clients with the lower total.

## 2.15.0

- Invoices now show each line's discounted amount beside it, on the invoice page and the PDF (#418).

## 2.14.1

- Fixed: an upgrade whose payment needed card authentication (3-D Secure) never changed the account's plan. The subscription moved to the new price, but the account kept its old plan and seat limit. Accounts upgraded that way before this release still show their old plan and need a one-off repair: see scripts/README.md.

## 2.14.0

- Billing → Plan shows how many people are on the team and how many seats the plan allows.

## 2.13.1

- Fixed: two invoices saved at the same moment could be given the same number.

## 2.13.0

- Downgrading is refused while the team has more people than the new plan allows, with how many to remove first.

## 2.12.0

- Change plan from Billing → Plan. An upgrade is charged straight away, prorated to the next billing date.
- Billing → Receipts lists every payment for the Tallyleaf plan, with a PDF of each.
- Billing → Payment method shows the card on file (brand, last four digits, expiry) and changes it on Stripe's billing page.
- Billing is for owners and billing admins.

## 2.11.0

- Send an invoice to the client by email, with the PDF attached.
- Discounts: a percentage off the whole invoice.

## 2.10.1

- Fixed: the invoice PDF showed the issue date a day early for some time zones.

## 2.10.0

- Team: add people to an account, up to the plan's seat limit. Each person is an owner, a billing admin or a member.

## 2.9.0

- Invoice notes: free text printed under the totals.
