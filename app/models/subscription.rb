# Our copy of an account's Stripe subscription, kept by
# Billing::SubscriptionSync. `plan` is the plan the subscription's price is
# for. It can be ahead of accounts.plan while an upgrade's payment is still
# incomplete.
class Subscription < ApplicationRecord
  # Stripe has moved the subscription but hasn't been paid for it: the
  # payment is waiting on the cardholder (3-D Secure) or was declined.
  PAYMENT_PENDING_STATUSES = %w[incomplete past_due].freeze

  belongs_to :account

  validates :stripe_subscription_id, presence: true, uniqueness: true
  validates :plan, inclusion: { in: Plan.names }

  def payment_pending?
    status.in?(PAYMENT_PENDING_STATUSES)
  end
end
