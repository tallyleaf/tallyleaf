class Membership < ApplicationRecord
  ROLES = %w[owner billing_admin member].freeze

  belongs_to :account
  belongs_to :user

  enum :role, ROLES.index_by(&:itself), default: "member", validate: true

  validates :user_id, uniqueness: { scope: :account_id }

  # Owners and billing admins see and change billing: the plan, receipts and
  # the payment method. They also add and remove people, since each person
  # is a paid seat. Members create and send invoices.
  def billing_access?
    owner? || billing_admin?
  end
end
