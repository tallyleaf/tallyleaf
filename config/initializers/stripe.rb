Stripe.api_key = Rails.application.credentials.dig(:stripe, :secret_key)

# Webhook payloads are read as this version shapes them (invoice.subscription,
# invoice.charge, a line's price). Change it together with the webhook
# endpoint's version in the Stripe dashboard.
Stripe.api_version = "2024-06-20"
