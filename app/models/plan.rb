# The plans an account can be on. accounts.plan stores the plan's name.
class Plan < Data.define(:name, :label, :seat_limit, :monthly_price)
  ALL = [
    new(name: "starter", label: "Starter", seat_limit: 5,   monthly_price: 49),
    new(name: "growth",  label: "Growth",  seat_limit: 25,  monthly_price: 249),
    new(name: "scale",   label: "Scale",   seat_limit: nil, monthly_price: 799)
  ].freeze

  class NotFound < StandardError; end

  class << self
    def all = ALL
    def names = ALL.map(&:name)

    def find(name)
      ALL.find { |plan| plan.name == name.to_s } or raise NotFound, "No plan named #{name.inspect}"
    end
  end

  # A nil seat_limit means unlimited.
  def unlimited_seats? = seat_limit.nil?

  def to_s = label
end
