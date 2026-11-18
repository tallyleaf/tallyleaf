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

  test "an upgrade paid without authentication takes effect at once" do
    account = accounts(:bluegate)

    sync "customer.subscription.updated", stripe_subscription(account, @scale), previous_attributes: { items: {} }

    assert_equal "scale", account.reload.plan
    assert_nil account.seat_limit
  end

  test "an upgrade that needs 3-D Secure takes effect when its invoice is paid" do
    account = accounts(:harlow)
    subscription = subscriptions(:harlow)

    # Stripe moves the subscription to Growth before the customer authenticates.
    sync "customer.subscription.updated", stripe_subscription(account, @growth, status: "past_due"), previous_attributes: { items: {} }

    assert_equal "starter", account.reload.plan
    assert_equal "growth", subscription.reload.plan
    assert subscription.payment_pending?

    # They authenticate, and the upgrade's invoice is paid.
    upgrade = stripe_invoice(subscription, billing_reason: "subscription_update", lines: [
      stripe_line(@starter, -3267, "Unused time on Starter after 18 Nov 2026"),
      stripe_line(@growth, 16600, "Remaining time on Growth after 18 Nov 2026")
    ])
    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: true)) do
      sync "invoice.paid", upgrade
    end

    assert_equal "growth", account.reload.plan
    assert_equal 25, account.seat_limit
    assert account.seats_available?
    assert_equal "active", subscription.reload.status

    payment = account.payments.sole
    assert_equal BigDecimal("133.33"), payment.amount
    assert_equal "3d_secure", payment.card_authentication
  end

  test "the subscription event after the payment doesn't change the plan" do
    account = accounts(:harlow)

    sync "customer.subscription.updated", stripe_subscription(account, @growth, status: "past_due"), previous_attributes: { items: {} }
    sync "customer.subscription.updated", stripe_subscription(account, @growth, status: "active"), previous_attributes: { status: "past_due" }

    # Only the status changed. The upgrade's invoice is what moves the account.
    assert_equal "starter", account.reload.plan
  end

  test "a renewal leaves a plan set by hand alone" do
    account = accounts(:bluegate)
    account.update!(plan: "scale") # a month's trial of Scale, from support

    sync "customer.subscription.updated", stripe_subscription(account, @growth), previous_attributes: { current_period_end: 1.day.ago.to_i }
    renewal = stripe_invoice(subscriptions(:bluegate), lines: [ stripe_line(@growth, 24900, "1 × Growth (at $249.00 / month)") ])
    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: false)) do
      sync "invoice.paid", renewal
    end

    assert_equal "scale", account.reload.plan
    assert_equal "growth", subscriptions(:bluegate).reload.plan
  end

  test "a renewal records the payment and keeps the plan" do
    account = accounts(:northpeak)
    renewal = stripe_invoice(subscriptions(:northpeak), lines: [ stripe_line(@scale, 79900, "1 × Scale (at $799.00 / month)") ])

    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: false)) do
      sync "invoice.paid", renewal
    end

    assert_equal "scale", account.reload.plan
    payment = account.payments.sole
    assert_equal BigDecimal("799.00"), payment.amount
    assert_nil payment.card_authentication
  end

  test "an invoice paid twice is one payment" do
    invoice = stripe_invoice(subscriptions(:northpeak), lines: [ stripe_line(@scale, 79900, "1 × Scale (at $799.00 / month)") ])

    Stripe::Charge.stub(:retrieve, stripe_charge(three_d_secure: false)) do
      assert_difference -> { Payment.count }, 1 do
        2.times { sync "invoice.paid", invoice }
      end
    end
  end

  test "an invoice for a subscription we don't know is ignored" do
    stray = stripe_invoice(Subscription.new(stripe_subscription_id: "sub_1QxUnknown"), lines: [ stripe_line(@growth, 24900, "1 × Growth") ])

    assert_no_difference -> { Payment.count } do
      sync "invoice.paid", stray
    end
  end

  test "a price that isn't one of our plans changes nothing" do
    account = accounts(:northpeak)
    one_off = stripe_subscription(account, @growth)
    one_off[:items][:data].first[:price][:id] = "price_1PsT9zHq2kL9mXwYSetupFee"

    sync "customer.subscription.updated", one_off

    assert_equal "scale", account.reload.plan
    assert_equal "scale", subscriptions(:northpeak).reload.plan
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

    def stripe_invoice(subscription, lines:, billing_reason: "subscription_cycle")
      {
        id: "in_#{SecureRandom.hex(8)}", object: "invoice", billing_reason:,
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
