require "test_helper"

class Billing::SubscriptionSyncTest < ActiveSupport::TestCase
  setup do
    @starter, @growth, @scale = Plan.find(:starter), Plan.find(:growth), Plan.find(:scale)
  end

  test "a new subscription sets the account's plan" do
    account = Account.create!(name: "Ashgrove Print", plan: "starter", stripe_customer_id: "cus_QxAshgrove")

    sync "customer.subscription.created", stripe_subscription(account, @scale, id: "sub_1QxAshgrove")

    assert_equal "scale", account.reload.plan
    assert_equal "sub_1QxAshgrove", account.subscription.stripe_subscription_id
    assert_equal "active", account.subscription.status
  end

  test "an upgrade takes effect when the subscription moves to the new price" do
    account = accounts(:bluegate)

    sync "customer.subscription.updated", stripe_subscription(account, @scale), previous_attributes: { items: {} }

    assert_equal "scale", account.reload.plan
    assert_nil account.seat_limit
  end

  test "an upgrade waits while its payment is incomplete" do
    account = accounts(:harlow)

    sync "customer.subscription.updated", stripe_subscription(account, @growth, status: "past_due"), previous_attributes: { items: {} }

    assert_equal "starter", account.reload.plan
    assert_equal "growth", subscriptions(:harlow).reload.plan
  end

  test "a renewal leaves the plan alone" do
    account = accounts(:northpeak)

    sync "customer.subscription.updated", stripe_subscription(account, @scale), previous_attributes: { current_period_end: 1.day.ago.to_i }

    assert_equal "scale", account.reload.plan
    assert_equal "active", subscriptions(:northpeak).reload.status
  end

  test "a paid invoice is recorded as a payment" do
    account = accounts(:harlow)
    renewal = stripe_invoice(subscriptions(:harlow), lines: [ stripe_line(@starter, 4900, "1 × Starter (at $49.00 / month)") ])

    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: true)) do
      sync "invoice.payment_succeeded", renewal
    end

    payment = account.payments.sole
    assert_equal BigDecimal("49.00"), payment.amount
    assert_equal "3d_secure", payment.card_authentication
  end

  test "an invoice paid twice is one payment" do
    invoice = stripe_invoice(subscriptions(:northpeak), lines: [ stripe_line(@scale, 79900, "1 × Scale (at $799.00 / month)") ])

    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: false)) do
      assert_difference -> { Payment.count }, 1 do
        2.times { sync "invoice.payment_succeeded", invoice }
      end
    end
  end

  private
    def sync(type, object, previous_attributes: nil)
      data = { object:, previous_attributes: }.compact
      Billing::SubscriptionSync.call(Stripe::Event.construct_from(id: "evt_#{SecureRandom.hex(8)}", type:, data:))
    end

    def stripe_subscription(account, plan, status: "active", id: account.subscription&.stripe_subscription_id)
      {
        id:, object: "subscription", customer: account.stripe_customer_id, status:,
        current_period_end: 1.month.from_now.to_i,
        items: { object: "list", data: [ { id: "si_#{account.id}", object: "subscription_item", price: { id: plan.stripe_price_id, object: "price" } } ] }
      }
    end

    def stripe_invoice(subscription, lines:)
      {
        id: "in_#{SecureRandom.hex(8)}", object: "invoice",
        subscription: subscription.stripe_subscription_id,
        amount_paid: lines.sum { |line| line[:amount] },
        currency: "usd",
        charge: "ch_#{SecureRandom.hex(8)}",
        status_transitions: { paid_at: Time.current.to_i },
        lines: { object: "list", data: lines }
      }
    end

    def stripe_line(plan, amount, description)
      { object: "line_item", amount:, description:, price: { id: plan.stripe_price_id, object: "price" } }
    end

    def stripe_charge(three_d_secure:)
      Stripe::Charge.construct_from(
        id: "ch_#{SecureRandom.hex(8)}", object: "charge",
        payment_method_details: {
          type: "card",
          card: { brand: "visa", last4: "4242", three_d_secure: (three_d_secure ? { result: "authenticated", version: "2.2.0" } : nil) }
        }
      )
    end
end
