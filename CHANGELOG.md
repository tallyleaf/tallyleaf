# Changelog

Newest first.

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
