# A payment for the account's Tallyleaf plan: one per paid Stripe invoice.
# Listed under Billing → Receipts.
class Payment < ApplicationRecord
  # How the cardholder had to confirm the payment; nil when they didn't.
  CARD_AUTHENTICATIONS = %w[3d_secure].freeze

  belongs_to :account

  validates :stripe_invoice_id, presence: true, uniqueness: true
  validates :amount, numericality: true
  validates :card_authentication, inclusion: { in: CARD_AUTHENTICATIONS }, allow_nil: true

  scope :newest_first, -> { order(paid_at: :desc) }

  def card_authenticated?
    card_authentication.present?
  end
end
