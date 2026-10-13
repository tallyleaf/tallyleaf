class Account < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :invoices, dependent: :destroy
  has_many :payments, dependent: :destroy
  has_one :subscription, dependent: :destroy

  validates :name, presence: true
  validates :plan, inclusion: { in: Plan.names }

  def current_plan
    Plan.find(plan)
  end

  # nil when the plan has no limit (Scale).
  def seat_limit
    current_plan.seat_limit
  end

  # Every membership takes a seat, whatever its role.
  def seats_used
    memberships.count
  end

  def seats_available?
    seat_limit.nil? || seats_used < seat_limit
  end
end
