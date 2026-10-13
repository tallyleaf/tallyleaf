# The plans an account can be on, each a monthly Stripe price.
# accounts.plan and subscriptions.plan store the plan's name.
class Plan < Data.define(:name, :label, :seat_limit, :monthly_price, :stripe_price_id)
  ALL = [
    new(name: "starter", label: "Starter", seat_limit: 5,   monthly_price: 49,  stripe_price_id: "price_1PsT4fHq2kL9mXwYa3Bc5dEf"),
    new(name: "growth",  label: "Growth",  seat_limit: 25,  monthly_price: 249, stripe_price_id: "price_1PsT4gHq2kL9mXwYk7Lm2nOp"),
    new(name: "scale",   label: "Scale",   seat_limit: nil, monthly_price: 799, stripe_price_id: "price_1PsT4hHq2kL9mXwYq9Rs4tUv")
  ].freeze

  class NotFound < StandardError; end

  class << self
    def all = ALL
    def names = ALL.map(&:name)

    def find(name)
      ALL.find { |plan| plan.name == name.to_s } or raise NotFound, "No plan named #{name.inspect}"
    end

    # The plan a Stripe price is for, or nil for a price that isn't one of
    # these (an old price, or a one-off charge).
    def for_price(stripe_price_id)
      ALL.find { |plan| plan.stripe_price_id == stripe_price_id }
    end
  end

  # A nil seat_limit means unlimited.
  def unlimited_seats? = seat_limit.nil?

  def to_s = label
end
