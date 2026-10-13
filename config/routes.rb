Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :invoices, only: %i[index show new create] do
    post :deliver, on: :member
  end

  resources :memberships, path: "team", only: %i[index create destroy]

  # Tallyleaf's own subscription: owners and billing admins only.
  namespace :billing do
    resource :plan, only: %i[show update]
    resources :receipts, only: %i[index show]
    resource :payment_method, only: %i[show edit]
  end

  namespace :webhooks do
    post "stripe", to: "stripe#create"
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "invoices#index"
end
